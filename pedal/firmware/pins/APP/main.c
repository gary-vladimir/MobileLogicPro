// Test firmware for the CH573F chip of the footswitch. It reports the level of every pin in its Bluetooth advertisement,
// so a computer can find which pin each button and each board signal uses.
// The power button of the board gives power for a short time only. PA12 high keeps the power on.
// The firmware sets PA12 high at the start and low after 2 minutes, which switches the board off.
// Every 50 ms it reads all other pins and then changes their internal resistors between pull-up and pull-down.
// A pin with the same level in both states has a stronger signal from the board. A pin that follows the resistor is open.
// The advertisement holds manufacturer data: company FF FF, the time since start in units of 0.1 s (2 bytes, low byte first),
// PA15 to PA0 and PB23 to PB0 with pull-up (2 and 3 bytes, low byte first), then the same 5 bytes with pull-down.
#include "CONFIG.h"
#include "HAL.h"

#define START_EVT  0x0001
#define SAMPLE_EVT 0x0002

#define POWER_PIN GPIO_Pin_12
// The CH573F has PA4, PA5 and PA8 to PA15. PA12 keeps the power on.
#define PINS_A (0x0000FF30 & ~POWER_PIN)
// The CH573F has PB4, PB7, PB10 to PB15, PB22 and PB23. PB10 and PB11 are the USB lines and stay untouched.
#define PINS_B 0x00C0F090
// One tick is 50 ms.
#define OFF_TICKS 2400

__attribute__((aligned(4))) uint32_t MEM_BUF[BLE_MEMHEAP_SIZE / 4];

static uint8_t task;
static uint8_t pullUp = TRUE;
static uint16_t ticks;

static uint8_t advertData[] = {
    0x02, GAP_ADTYPE_FLAGS, GAP_ADTYPE_FLAGS_BREDR_NOT_SUPPORTED,
    15, GAP_ADTYPE_MANUFACTURER_SPECIFIC, 0xFF, 0xFF,
    0, 0,
    0, 0, 0, 0, 0,
    0, 0, 0, 0, 0
};

static uint8_t scanRspData[] = {
    11, GAP_ADTYPE_LOCAL_NAME_COMPLETE, 'P', 'e', 'd', 'a', 'l', ' ', 'P', 'i', 'n', 's'
};

static void stateChanged(gapRole_States_t state)
{
}

static gapRolesBroadcasterCBs_t callbacks = {stateChanged, NULL};

static void sample(void)
{
    uint32_t a = R32_PA_PIN;
    uint32_t b = R32_PB_PIN;
    uint8_t *out = advertData + (pullUp ? 9 : 14);
    out[0] = a;
    out[1] = a >> 8;
    out[2] = b;
    out[3] = b >> 8;
    out[4] = b >> 16;

    pullUp = !pullUp;
    GPIOA_ModeCfg(PINS_A, pullUp ? GPIO_ModeIN_PU : GPIO_ModeIN_PD);
    GPIOB_ModeCfg(PINS_B, pullUp ? GPIO_ModeIN_PU : GPIO_ModeIN_PD);

    ticks++;
    if(ticks == OFF_TICKS)
    {
        GPIOA_ResetBits(POWER_PIN);
    }
    advertData[7] = ticks / 2;
    advertData[8] = (ticks / 2) >> 8;
    GAP_UpdateAdvertisingData(task, TRUE, sizeof(advertData), advertData);
}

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
        GAPRole_BroadcasterStartDevice(&callbacks);
        tmos_start_task(task, SAMPLE_EVT, MS1_TO_SYSTEM_TIME(50));
        return events ^ START_EVT;
    }
    if(events & SAMPLE_EVT)
    {
        sample();
        tmos_start_task(task, SAMPLE_EVT, MS1_TO_SYSTEM_TIME(50));
        return events ^ SAMPLE_EVT;
    }
    return 0;
}

static void start(void)
{
    uint8_t enable = TRUE;
    uint8_t type = GAP_ADTYPE_ADV_SCAN_IND;
    // 48 units of 0.625 ms are 30 ms between advertisements.
    uint16_t interval = 48;

    task = TMOS_ProcessEventRegister(processEvent);
    GAPRole_SetParameter(GAPROLE_ADVERT_ENABLED, sizeof(enable), &enable);
    GAPRole_SetParameter(GAPROLE_ADV_EVENT_TYPE, sizeof(type), &type);
    GAPRole_SetParameter(GAPROLE_SCAN_RSP_DATA, sizeof(scanRspData), scanRspData);
    GAPRole_SetParameter(GAPROLE_ADVERT_DATA, sizeof(advertData), advertData);
    GAP_SetParamValue(TGAP_DISC_ADV_INT_MIN, interval);
    GAP_SetParamValue(TGAP_DISC_ADV_INT_MAX, interval);

    GPIOA_ModeCfg(PINS_A, GPIO_ModeIN_PU);
    GPIOB_ModeCfg(PINS_B, GPIO_ModeIN_PU);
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
    GAPRole_BroadcasterInit();
    start();
    loop();
}
