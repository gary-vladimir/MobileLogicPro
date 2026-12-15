// Test firmware for the CH573F chip of the footswitch. It searches the pin that sends data to the four lights.
// Each light is an RGB light with a driver chip that takes its colour from one data line (the WS2812 protocol).
// A light keeps the last colour that it received. The firmware sends a different pattern on each free pin,
// so the pattern that stays on the lights shows the pin. A pattern is a number of lights and a colour.
// The colours are blue, white and yellow, because they look the same when the lights swap red and green.
// 3 s after the start, with PA15 as an input:
//   PA5: 1 blue, PA10: 2 blue, PA11: 3 blue, PA13: 4 blue, PA14: 1 white, PA15: 2 white.
// 13 s after the start, with PA15 high, in case PA15 switches the power of the lights on:
//   PA5: 3 white, PA10: 4 white, PA11: 1 yellow, PA13: 2 yellow, PA14: 3 yellow.
// The firmware keeps the power on with PA12 and switches the board off after 2 minutes.
// The advertisement has the name "Pedal Lights" and manufacturer data: company FF FF, then the number of the last step.
#include "CONFIG.h"
#include "HAL.h"

#define START_EVT 0x0001
#define TICK_EVT  0x0002

#define POWER_PIN GPIO_Pin_12
// One tick is 50 ms.
#define FIRST_TICK  60
#define SECOND_TICK 260
#define OFF_TICKS   2400

#define LIGHTS 4
#define LEVEL  0x30

enum { BLUE, WHITE, YELLOW };

typedef struct
{
    uint32_t pin;
    uint8_t  count;
    uint8_t  colour;
} step_t;

static const step_t firstSteps[] = {
    {GPIO_Pin_5, 1, BLUE}, {GPIO_Pin_10, 2, BLUE}, {GPIO_Pin_11, 3, BLUE}, {GPIO_Pin_13, 4, BLUE},
    {GPIO_Pin_14, 1, WHITE}, {GPIO_Pin_15, 2, WHITE}
};
static const step_t secondSteps[] = {
    {GPIO_Pin_5, 3, WHITE}, {GPIO_Pin_10, 4, WHITE}, {GPIO_Pin_11, 1, YELLOW}, {GPIO_Pin_13, 2, YELLOW},
    {GPIO_Pin_14, 3, YELLOW}
};

__attribute__((aligned(4))) uint32_t MEM_BUF[BLE_MEMHEAP_SIZE / 4];

static uint8_t task;
static uint16_t ticks;

static uint8_t advertData[] = {
    0x02, GAP_ADTYPE_FLAGS, GAP_ADTYPE_FLAGS_BREDR_NOT_SUPPORTED,
    4, GAP_ADTYPE_MANUFACTURER_SPECIFIC, 0xFF, 0xFF, 0
};

static uint8_t scanRspData[] = {
    13, GAP_ADTYPE_LOCAL_NAME_COMPLETE, 'P', 'e', 'd', 'a', 'l', ' ', 'L', 'i', 'g', 'h', 't', 's'
};

#define NOP5 __asm__ volatile("nop\nnop\nnop\nnop\nnop")

// Sends the bytes on one pin of port A, first bit of each byte first. The clock of the chip is 60 MHz, so one nop is about 17 ns.
// A 1 is about 0.8 us high, a 0 is about 0.3 us high. The function runs from RAM and without interrupts, because the timing is strict.
__attribute__((section(".highcode")))
__attribute__((noinline))
static void sendBytes(uint32_t pin, const uint8_t *data, uint8_t length)
{
    uint32_t high = R32_PA_OUT | pin;
    uint32_t low = R32_PA_OUT & ~pin;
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

static void show(const step_t *step)
{
    uint8_t data[LIGHTS * 3];
    uint32_t irq;
    uint8_t light;

    for(light = 0; light < LIGHTS; light++)
    {
        uint8_t on = light < step->count;
        data[light * 3] = on && step->colour != BLUE ? LEVEL : 0;
        data[light * 3 + 1] = on && step->colour != BLUE ? LEVEL : 0;
        data[light * 3 + 2] = on && step->colour != YELLOW ? LEVEL : 0;
    }
    GPIOA_ResetBits(step->pin);
    GPIOA_ModeCfg(step->pin, GPIO_ModeOut_PP_5mA);
    // A low level of more than 0.3 ms starts a new set of colours.
    mDelayuS(400);
    SYS_DisableAllIrq(&irq);
    sendBytes(step->pin, data, sizeof(data));
    SYS_RecoverIrq(irq);
    mDelayuS(400);
    GPIOA_ModeCfg(step->pin, GPIO_ModeIN_PD);
}

static void stateChanged(gapRole_States_t state)
{
}

static gapRolesBroadcasterCBs_t callbacks = {stateChanged, NULL};

static void tick(void)
{
    uint8_t index;

    ticks++;
    if(ticks == FIRST_TICK)
    {
        for(index = 0; index < sizeof(firstSteps) / sizeof(firstSteps[0]); index++)
        {
            show(&firstSteps[index]);
        }
        advertData[7] = 1;
    }
    if(ticks == SECOND_TICK)
    {
        GPIOA_SetBits(GPIO_Pin_15);
        GPIOA_ModeCfg(GPIO_Pin_15, GPIO_ModeOut_PP_5mA);
        mDelaymS(20);
        for(index = 0; index < sizeof(secondSteps) / sizeof(secondSteps[0]); index++)
        {
            show(&secondSteps[index]);
        }
        advertData[7] = 2;
    }
    if(ticks == OFF_TICKS)
    {
        GPIOA_ResetBits(POWER_PIN);
    }
    if(ticks == FIRST_TICK || ticks == SECOND_TICK)
    {
        GAP_UpdateAdvertisingData(task, TRUE, sizeof(advertData), advertData);
    }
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
        tmos_start_task(task, TICK_EVT, MS1_TO_SYSTEM_TIME(50));
        return events ^ START_EVT;
    }
    if(events & TICK_EVT)
    {
        tick();
        tmos_start_task(task, TICK_EVT, MS1_TO_SYSTEM_TIME(50));
        return events ^ TICK_EVT;
    }
    return 0;
}

static void start(void)
{
    uint8_t enable = TRUE;
    uint8_t type = GAP_ADTYPE_ADV_SCAN_IND;
    // 80 units of 0.625 ms are 50 ms between advertisements.
    uint16_t interval = 80;

    task = TMOS_ProcessEventRegister(processEvent);
    GAPRole_SetParameter(GAPROLE_ADVERT_ENABLED, sizeof(enable), &enable);
    GAPRole_SetParameter(GAPROLE_ADV_EVENT_TYPE, sizeof(type), &type);
    GAPRole_SetParameter(GAPROLE_SCAN_RSP_DATA, sizeof(scanRspData), scanRspData);
    GAPRole_SetParameter(GAPROLE_ADVERT_DATA, sizeof(advertData), advertData);
    GAP_SetParamValue(TGAP_DISC_ADV_INT_MIN, interval);
    GAP_SetParamValue(TGAP_DISC_ADV_INT_MAX, interval);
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
