// Firmware of the loop pedal for the CH573F chip of the Enya footswitch.
// The pedal is a Bluetooth Low Energy peripheral with the name "Loop Pedal" and one service with one characteristic.
// The characteristic holds one byte: bit 0 is 1 while button 1 is down, bit 1 is for button 2, bit 2 for button 3
// and bit 3 for button 4. The pedal notifies each change of the byte.
// The power button of the board gives power for a short time only, so the firmware keeps the power on with PA12.
// To switch the pedal off, hold the power button for 1.5 seconds and release it.
// The pedal switches off by itself after 10 minutes without a connected app.
// A second characteristic takes 12 bytes: the red, green and blue level of each of the four lights, light 1 first.
// The app writes it to show the state of the loop. While no app is connected, light 1 is blue.
#include "CONFIG.h"
#include "HAL.h"

#define START_EVT 0x0001
#define POLL_EVT  0x0002

// PA12 high keeps the power of the board on.
#define POWER_PIN    GPIO_Pin_12
// PA4 is low while the power button is down.
#define POWER_BUTTON GPIO_Pin_4
// PB4, PB7, PB12 and PB13 are low while buttons 1 to 4 are down.
#define BUTTON_PINS  (GPIO_Pin_4 | GPIO_Pin_7 | GPIO_Pin_12 | GPIO_Pin_13)
// PA11 sends the colours to the four lights. Light 1 is the first light on the line.
#define LIGHT_PIN    GPIO_Pin_11
#define LIGHTS       4

// One poll is 5 ms. After a change the firmware ignores the same button for 20 ms, because the contact of a button bounces.
#define POLL_TIME      MS1_TO_SYSTEM_TIME(5)
#define DEBOUNCE_POLLS 4
#define OFF_POLLS      300
// 10 minutes without a connected app.
#define IDLE_POLLS     120000

__attribute__((aligned(4))) uint32_t MEM_BUF[BLE_MEMHEAP_SIZE / 4];

// F0A68958-AE3F-473D-B2F9-6DF09E5867B3, last byte first.
static const uint8_t serviceUUID[ATT_UUID_SIZE] = {
    0xB3, 0x67, 0x58, 0x9E, 0xF0, 0x6D, 0xF9, 0xB2, 0x3D, 0x47, 0x3F, 0xAE, 0x58, 0x89, 0xA6, 0xF0
};
// F208F8FD-B08B-4C5B-BFEA-BB5F9EA2490E, last byte first.
static const uint8_t buttonsUUID[ATT_UUID_SIZE] = {
    0x0E, 0x49, 0xA2, 0x9E, 0x5F, 0xBB, 0xEA, 0xBF, 0x5B, 0x4C, 0x8B, 0xB0, 0xFD, 0xF8, 0x08, 0xF2
};

// A5455726-2343-4D75-8F31-043EE400870C, last byte first.
static const uint8_t lightsUUID[ATT_UUID_SIZE] = {
    0x0C, 0x87, 0x00, 0xE4, 0x3E, 0x04, 0x31, 0x8F, 0x75, 0x4D, 0x43, 0x23, 0x26, 0x57, 0x45, 0xA5
};

static const uint32_t buttonPins[4] = {GPIO_Pin_4, GPIO_Pin_7, GPIO_Pin_12, GPIO_Pin_13};

static uint8_t task;
static uint16_t connection = GAP_CONNHANDLE_INIT;
static uint8_t mask;
static uint8_t sent;
static uint32_t polls;
static uint32_t changed[4];
static uint8_t armed;
static uint16_t held;
static uint32_t idle;
// Red, green and blue of each light, as the app writes them.
static uint8_t lights[LIGHTS * 3];
static uint8_t lightsChanged;
static const uint8_t waiting[LIGHTS * 3] = {0, 0, 16};

static const gattAttrType_t service = {ATT_UUID_SIZE, serviceUUID};
static uint8_t properties = GATT_PROP_READ | GATT_PROP_NOTIFY;
static uint8_t lightsProperties = GATT_PROP_WRITE | GATT_PROP_WRITE_NO_RSP;
static gattCharCfg_t config[PERIPHERAL_MAX_CONNECTION];

static gattAttribute_t table[] = {
    {{ATT_BT_UUID_SIZE, primaryServiceUUID}, GATT_PERMIT_READ, 0, (uint8_t *)&service},
    {{ATT_BT_UUID_SIZE, characterUUID}, GATT_PERMIT_READ, 0, &properties},
    {{ATT_UUID_SIZE, buttonsUUID}, GATT_PERMIT_READ, 0, &mask},
    {{ATT_BT_UUID_SIZE, clientCharCfgUUID}, GATT_PERMIT_READ | GATT_PERMIT_WRITE, 0, (uint8_t *)config},
    {{ATT_BT_UUID_SIZE, characterUUID}, GATT_PERMIT_READ, 0, &lightsProperties},
    {{ATT_UUID_SIZE, lightsUUID}, GATT_PERMIT_WRITE, 0, lights},
};
#define VALUE_INDEX 2

static uint8_t advertData[] = {
    0x02, GAP_ADTYPE_FLAGS, GAP_ADTYPE_FLAGS_GENERAL | GAP_ADTYPE_FLAGS_BREDR_NOT_SUPPORTED,
    17, GAP_ADTYPE_128BIT_COMPLETE,
    0xB3, 0x67, 0x58, 0x9E, 0xF0, 0x6D, 0xF9, 0xB2, 0x3D, 0x47, 0x3F, 0xAE, 0x58, 0x89, 0xA6, 0xF0
};

static uint8_t scanRspData[] = {
    11, GAP_ADTYPE_LOCAL_NAME_COMPLETE, 'L', 'o', 'o', 'p', ' ', 'P', 'e', 'd', 'a', 'l'
};

static uint8_t deviceName[GAP_DEVICE_NAME_LEN] = "Loop Pedal";

static void setLights(const uint8_t *colours)
{
    tmos_memcpy(lights, colours, sizeof(lights));
    lightsChanged = TRUE;
}

#define NOP5 __asm__ volatile("nop\nnop\nnop\nnop\nnop")

// Sends the bytes on the pin of the lights, first bit of each byte first. The lights use the WS2812 protocol.
// The clock of the chip is 60 MHz, so one nop is about 17 ns. A 1 is about 0.8 us high, a 0 is about 0.3 us high.
// The function runs from RAM and without interrupts, because the timing is strict.
__attribute__((section(".highcode")))
__attribute__((noinline))
static void sendBytes(const uint8_t *data, uint8_t length)
{
    uint32_t high = R32_PA_OUT | LIGHT_PIN;
    uint32_t low = R32_PA_OUT & ~LIGHT_PIN;
    uint8_t index;
    uint8_t bit;

    for(index = 0; index < length; index++)
    {
        uint8_t value = data[index];
        for(bit = 0; bit < 8; bit++)
        {
            if(value & 0x80)
            {
                R32_PA_OUT = high;
                NOP5; NOP5; NOP5; NOP5; NOP5; NOP5; NOP5; NOP5; NOP5;
                R32_PA_OUT = low;
                NOP5; NOP5; NOP5;
            }
            else
            {
                R32_PA_OUT = high;
                NOP5; NOP5; NOP5;
                R32_PA_OUT = low;
                NOP5; NOP5; NOP5; NOP5; NOP5; NOP5; NOP5; NOP5; NOP5;
            }
            value <<= 1;
        }
    }
}

// The lights take green first, then red, then blue.
static void showLights(void)
{
    uint8_t data[LIGHTS * 3];
    uint32_t irq;
    uint8_t light;

    for(light = 0; light < LIGHTS; light++)
    {
        data[light * 3] = lights[light * 3 + 1];
        data[light * 3 + 1] = lights[light * 3];
        data[light * 3 + 2] = lights[light * 3 + 2];
    }
    SYS_DisableAllIrq(&irq);
    sendBytes(data, sizeof(data));
    SYS_RecoverIrq(irq);
}

static bStatus_t readAttribute(uint16_t connHandle, gattAttribute_t *attribute, uint8_t *value, uint16_t *length,
                               uint16_t offset, uint16_t maxLength, uint8_t method)
{
    if(offset > 0)
    {
        return ATT_ERR_ATTR_NOT_LONG;
    }
    if(attribute->type.len != ATT_UUID_SIZE || !tmos_memcmp(attribute->type.uuid, buttonsUUID, ATT_UUID_SIZE))
    {
        *length = 0;
        return ATT_ERR_ATTR_NOT_FOUND;
    }
    *length = 1;
    value[0] = mask;
    return SUCCESS;
}

static bStatus_t writeAttribute(uint16_t connHandle, gattAttribute_t *attribute, uint8_t *value, uint16_t length,
                                uint16_t offset, uint8_t method)
{
    if(attribute->type.len == ATT_UUID_SIZE && tmos_memcmp(attribute->type.uuid, lightsUUID, ATT_UUID_SIZE))
    {
        if(offset != 0)
        {
            return ATT_ERR_ATTR_NOT_LONG;
        }
        if(length != sizeof(lights))
        {
            return ATT_ERR_INVALID_VALUE_SIZE;
        }
        setLights(value);
        return SUCCESS;
    }
    // The other attribute that a central can write is the switch for the notifications.
    if(attribute->type.len == ATT_BT_UUID_SIZE &&
       BUILD_UINT16(attribute->type.uuid[0], attribute->type.uuid[1]) == GATT_CLIENT_CHAR_CFG_UUID)
    {
        return GATTServApp_ProcessCCCWriteReq(connHandle, attribute, value, length, offset, GATT_CLIENT_CFG_NOTIFY);
    }
    return ATT_ERR_ATTR_NOT_FOUND;
}

static gattServiceCBs_t serviceCallbacks = {readAttribute, writeAttribute, NULL};

static void linkChanged(uint16_t connHandle, uint8_t changeType)
{
    if(connHandle != LOOPBACK_CONNHANDLE &&
       (changeType == LINKDB_STATUS_UPDATE_REMOVED ||
        (changeType == LINKDB_STATUS_UPDATE_STATEFLAGS && !linkDB_Up(connHandle))))
    {
        GATTServApp_InitCharCfg(connHandle, config);
    }
}

// Returns TRUE when the central has the value of the byte, or when no central wants it.
static uint8_t notify(void)
{
    attHandleValueNoti_t notification;

    if(connection == GAP_CONNHANDLE_INIT || !(GATTServApp_ReadCharCfg(connection, config) & GATT_CLIENT_CFG_NOTIFY))
    {
        return TRUE;
    }
    notification.len = 1;
    notification.pValue = GATT_bm_alloc(connection, ATT_HANDLE_VALUE_NOTI, 1, NULL, 0);
    if(notification.pValue == NULL)
    {
        return FALSE;
    }
    notification.pValue[0] = mask;
    notification.handle = table[VALUE_INDEX].handle;
    if(GATT_Notification(connection, &notification, FALSE) != SUCCESS)
    {
        GATT_bm_free((gattMsg_t *)&notification, ATT_HANDLE_VALUE_NOTI);
        return FALSE;
    }
    return TRUE;
}

static void switchOff(void)
{
    tmos_memset(lights, 0, sizeof(lights));
    showLights();
    GPIOA_ResetBits(POWER_PIN);
}

static void poll(void)
{
    uint32_t pins = R32_PB_PIN;
    uint8_t next = mask;
    uint8_t index;

    polls++;
    for(index = 0; index < 4; index++)
    {
        uint8_t down = (pins & buttonPins[index]) == 0;
        if(down != ((mask >> index) & 1) && polls - changed[index] >= DEBOUNCE_POLLS)
        {
            next ^= 1 << index;
            changed[index] = polls;
        }
    }
    mask = next;
    if(mask != sent && notify())
    {
        sent = mask;
    }
    if(lightsChanged)
    {
        lightsChanged = FALSE;
        showLights();
    }

    // The power button is still down from the start of the pedal, so it counts only after its first release.
    if(R32_PA_PIN & POWER_BUTTON)
    {
        armed = TRUE;
        held = 0;
    }
    else if(armed && ++held >= OFF_POLLS)
    {
        // Dark lights show that the pedal goes off when the button goes up.
        switchOff();
        armed = FALSE;
    }

    // A pedal that nobody uses switches off, so it does not empty its battery.
    if(connection != GAP_CONNHANDLE_INIT)
    {
        idle = 0;
    }
    else if(++idle == IDLE_POLLS)
    {
        switchOff();
    }
}

static void stateChanged(gapRole_States_t state, gapRoleEvent_t *event)
{
    if(state == GAPROLE_CONNECTED && event->gap.opcode == GAP_LINK_ESTABLISHED_EVENT)
    {
        connection = event->linkCmpl.connectionHandle;
    }
    else if((state == GAPROLE_ADVERTISING || state == GAPROLE_WAITING) && event->gap.opcode == GAP_LINK_TERMINATED_EVENT)
    {
        uint8_t enable = TRUE;
        connection = GAP_CONNHANDLE_INIT;
        setLights(waiting);
        GAPRole_SetParameter(GAPROLE_ADVERT_ENABLED, sizeof(enable), &enable);
    }
}

static void rssiRead(uint16_t connHandle, int8_t rssi)
{
}

static void parametersChanged(uint16_t connHandle, uint16_t interval, uint16_t latency, uint16_t timeout)
{
}

static gapRolesCBs_t roleCallbacks = {stateChanged, rssiRead, parametersChanged};
static gapBondCBs_t bondCallbacks = {NULL, NULL};

static uint16_t processEvent(uint8_t taskID, uint16_t events)
{
    if(events & SYS_EVENT_MSG)
    {
        uint8_t *message = tmos_msg_receive(task);
        if(message != NULL)
        {
            tmos_msg_deallocate(message);
        }
        return events ^ SYS_EVENT_MSG;
    }
    if(events & START_EVT)
    {
        GAPRole_PeripheralStartDevice(task, &bondCallbacks, &roleCallbacks);
        tmos_start_task(task, POLL_EVT, POLL_TIME);
        return events ^ START_EVT;
    }
    if(events & POLL_EVT)
    {
        poll();
        tmos_start_task(task, POLL_EVT, POLL_TIME);
        return events ^ POLL_EVT;
    }
    return 0;
}

static void start(void)
{
    uint8_t enable = TRUE;
    // 80 units of 0.625 ms are 50 ms between advertisements.
    uint16_t interval = 80;

    task = TMOS_ProcessEventRegister(processEvent);
    GAPRole_SetParameter(GAPROLE_ADVERT_ENABLED, sizeof(enable), &enable);
    GAPRole_SetParameter(GAPROLE_SCAN_RSP_DATA, sizeof(scanRspData), scanRspData);
    GAPRole_SetParameter(GAPROLE_ADVERT_DATA, sizeof(advertData), advertData);
    GAP_SetParamValue(TGAP_DISC_ADV_INT_MIN, interval);
    GAP_SetParamValue(TGAP_DISC_ADV_INT_MAX, interval);

    GGS_AddService(GATT_ALL_SERVICES);
    GATTServApp_AddService(GATT_ALL_SERVICES);
    GGS_SetParameter(GGS_DEVICE_NAME_ATT, GAP_DEVICE_NAME_LEN, deviceName);
    GATTServApp_InitCharCfg(INVALID_CONNHANDLE, config);
    linkDB_Register(linkChanged);
    GATTServApp_RegisterService(table, GATT_NUM_ATTRS(table), GATT_MAX_ENCRYPT_KEY_SIZE, &serviceCallbacks);

    GPIOB_ModeCfg(BUTTON_PINS, GPIO_ModeIN_PU);
    GPIOA_ModeCfg(POWER_BUTTON, GPIO_ModeIN_PU);
    GPIOA_ResetBits(LIGHT_PIN);
    GPIOA_ModeCfg(LIGHT_PIN, GPIO_ModeOut_PP_5mA);
    setLights(waiting);
    tmos_set_event(task, START_EVT);
}

// The main loop runs from RAM, as in the examples of the kit.
__attribute__((section(".highcode")))
__attribute__((noinline))
static void loop(void)
{
    while(1)
    {
        TMOS_SystemProcess();
    }
}

int main(void)
{
    GPIOA_SetBits(POWER_PIN);
    GPIOA_ModeCfg(POWER_PIN, GPIO_ModeOut_PP_5mA);
    SetSysClock(CLK_SOURCE_PLL_60MHz);
    CH57X_BLEInit();
    HAL_Init();
    GAPRole_PeripheralInit();
    start();
    loop();
}
