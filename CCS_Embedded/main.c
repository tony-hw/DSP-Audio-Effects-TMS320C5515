//
/* FILENAME: main.c (VERSION WITHOUT VISUAL ARTIFACTS)                       /
/ TDS PROJECT: Wah-Wah and Phaser Audio Effects                              */
//

#include "stdio.h"
#include "usbstk5515.h"
#include "usbstk5515_led.h"
#include "aic3204.h"
#include "PLL.h"
#include "oled.h"
#include "pushbuttons.h"
#include "stereo.h"
#include <math.h>

// ---------------------------------------------------------------------------
// MODE CONFIGURATION
// 1 = Variable state filter: manually change fc
// 2 = Wah-wah filter: vary damping with pushbuttons
// 3 = All-pass filter: manually change fc
// 4 = All-pass filter: vary damping with pushbuttons
// 5 = Phaser filter: manually change fc
// 6 = Phaser filter: vary damping with pushbuttons
// ---------------------------------------------------------------------------
#define MODE 1

#define SAMPLES_PER_SECOND 48000
#define GAIN_IN_dB 0
#define Q_SHIFT 15
#define PI 3.14159265

// global variables
Int16 left_input, right_input, mono_input;
long xn, output_long;
unsigned int Step = 0;
unsigned int Prev_Step = 99;

// buffer
char msg_buffer[25];

// counters
int counter_buttons = 0;
int counter_math = 0;
int recalc_needed = 0;

// variables to control frequency
int fc = 1000;
int lfo_dir = 1;
int lfo_speed = 10;

// variable state filter variables
#if (MODE == 1) || (MODE == 2)
long y_l_prev = 0;
long y_b_prev = 0;
long F1_variable = 0;
long Q1_variable = 3277;
#endif

// all-pass filter variables
#if (MODE >= 3)
long c_fix = -20000;
long alpha_fix = 0;
long x_z1 = 0, x_z2 = 0;
long yap_z1 = 0, yap_z2 = 0;
#endif

void main( void )
{
    /* Initialize BSL */
    USBSTK5515_init( );

	/* Initialize PLL */
	pll_frequency_setup(120);

    /* Initialise hardware interface and I2C for code */
    aic3204_hardware_init();

    /* Initialise the AIC3204 codec */
	aic3204_init();

	/* Turn off the 4 coloured LEDs */
	USBSTK5515_ULED_init();

	/* Initialise the OLED LCD display */
	oled_init();
	SAR_init();

	/* Setup sampling frequency and 30dB gain for microphone */
	set_sampling_frequency_and_gain(SAMPLES_PER_SECOND, GAIN_IN_dB);

	/* Default to XF LED off */
	asm(" bclr XF");


    while(1)
    {

    	aic3204_codec_read(&left_input, &right_input); // Configured for one interrupt per two channels.

        mono_input = stereo_to_mono(left_input, right_input);


        xn = (long)mono_input >> 2;

        // button logic
        counter_buttons++;
        if (counter_buttons >= 50)
        {
            counter_buttons = 0;
            Step = pushbuttons_read(4);

            if (Step != Prev_Step)
            {
                // manual fc controls
                #if (MODE == 1) || (MODE == 3) || (MODE == 5)
                    if ((Step > Prev_Step && !(Prev_Step == 1 && Step == 4)) || (Prev_Step == 4 && Step == 1)){
                        if (fc < 4000) fc += 200;
                    } else {
                        if (fc > 200) fc -= 200;
                    }

                    // sprintf fills msg_buffer with the value for the bottom line of the display

                    sprintf(msg_buffer, "Fc: %d Hz            ", fc);

                    #if MODE == 1
                        oled_display_message("VSF MANUAL        ", msg_buffer);
                    #elif MODE == 3
                        oled_display_message("WAH MANUAL   	     ", msg_buffer);
                    #else
                        oled_display_message("PHASER MANUAL       ", msg_buffer);
                    #endif
                    recalc_needed = 1;

                // control Q with buttons for wah-wah with variable state filter
                #elif (MODE == 2)
                    if ((Step > Prev_Step && !(Prev_Step == 1 && Step == 4)) || (Prev_Step == 4 && Step == 1)){
                        if (Q1_variable < 10000) Q1_variable += 500;
                    } else {
                        if (Q1_variable > 500) Q1_variable -= 500;
                    }

                    sprintf(msg_buffer, "Q: %ld                ", Q1_variable);
                    oled_display_message("VSF AUTO        ", msg_buffer);

                // control Q for wah-wah with band-pass and phaser
                #elif (MODE == 4) || (MODE == 6)
                    if ((Step > Prev_Step && !(Prev_Step == 1 && Step == 4)) || (Prev_Step == 4 && Step == 1)){
                        if (c_fix > -30500) c_fix -= 600;
                    } else {
                        if (c_fix < -8000) c_fix += 600;
                    }

                    long percentage = (-c_fix - 8000);
                    percentage = (percentage * 100) / 22500;
                    if(percentage < 0) percentage = 0;
                    if(percentage > 100) percentage = 100;


                    sprintf(msg_buffer, "Intens: %ld%%              ", percentage);

                    #if MODE == 4
                        oled_display_message("WAH AUTO        ", msg_buffer);
                    #else
                        oled_display_message("PHASER AUTO       ", msg_buffer);
                    #endif
                    recalc_needed = 1;
                #endif

                Prev_Step = Step;
                Step = 2;
            }
        }

        // mathematical values calculation
        counter_math++;
        if (counter_math >= 100 || recalc_needed == 1)
        {
            counter_math = 0;
            recalc_needed = 0;

            #if (MODE == 2) || (MODE == 4) || (MODE == 6)
                if(lfo_dir == 1) {
                    fc += lfo_speed;
                    if(fc >= 3000) { fc = 3000; lfo_dir = -1; }
                } else {
                    fc -= lfo_speed;
                    if(fc <= 300) { fc = 300; lfo_dir = 1; }
                }
            #endif

            #if (MODE == 1) || (MODE == 2)
                F1_variable = ((long)fc * 17) >> 2;
            #elif (MODE >= 3)
                float omega = 2.0 * PI * (float)fc / 48000.0;
                float d_val = -cos(omega);
                float c_float = (float)c_fix / 32768.0;
                float alpha_val = d_val * (1.0 - c_float);
                alpha_fix = (long)(alpha_val * 32768.0);
            #endif
        }

        // Sample-by-sample DSP processing

        // variable state filter
        #if (MODE == 1) || (MODE == 2)

            long t1 = ((long long)Q1_variable * y_b_prev) >> Q_SHIFT;
            long yhn = xn - y_l_prev - t1;
            long t2 = ((long long)F1_variable * yhn) >> Q_SHIFT;
            long ybn = t2 + y_b_prev;
            long t3 = ((long long)F1_variable * ybn) >> Q_SHIFT;
            long yln = t3 + y_l_prev;
            output_long = (xn + ybn) << 1;
            y_l_prev = yln;
            y_b_prev = ybn;

        // all-pass filter
        #elif (MODE >= 3)

            long t1 = -((long long)c_fix * xn) >> Q_SHIFT;
            long t2 = ((long long)alpha_fix * x_z1) >> Q_SHIFT;
            long t4 = -((long long)alpha_fix * yap_z1) >> Q_SHIFT;
            long t5 = ((long long)c_fix * yap_z2) >> Q_SHIFT;
            long yap_n = t1 + t2 + x_z2 + t4 + t5;
            #if (MODE == 5) || (MODE == 6)
                output_long = (xn + yap_n);
            #else
                output_long = (xn - yap_n);
            #endif
            x_z2 = x_z1; x_z1 = xn;
            yap_z2 = yap_z1; yap_z1 = yap_n;
        #endif

        // 5. OUTPUT
        if (output_long > 32767) output_long = 32767;
        else if (output_long < -32768) output_long = -32768;
        aic3204_codec_write((Int16)output_long, (Int16)output_long);
    }
    aic3204_disable();
}
