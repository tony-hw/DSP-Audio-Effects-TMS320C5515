# Real-time audio DSP: Wah-wah & phaser effects

![C](https://img.shields.io/badge/Language-C-blue.svg)
![MATLAB](https://img.shields.io/badge/Language-MATLAB-orange.svg)
![Hardware](https://img.shields.io/badge/Hardware-TMS320C5515_eZdsp-green.svg)

## 1. Project overview
This project implements digital audio effects (wah-wah and phaser) in real-time using a **Texas Instruments TMS320C5515 eZdsp** board. 

The development was divided into two phases:
1. **Algorithm design & simulation (MATLAB):** Floating-point theoretical validation using state-variable and all-pass filters.
2. **Embedded implementation (C / Code Composer Studio):** Real-time processing using fixed-point arithmetic, hardware interrupts, and polling via the AIC3204 audio codec.

## 2. Technical skills demonstrated
* **Embedded C programming:** Writing efficient sample-by-sample processing loops.
* **Fixed-point arithmetic:** Avoided floating-point overhead on the DSP by utilizing Q15 formatting (`#define Q_SHIFT 15`) and bitwise operations to prevent processor bottlenecks.
* **Hardware interfacing:** Interaction with pushbuttons for manual/automatic control and OLED display for UI feedback via I2C.
* **Digital signal processing (DSP):** Implementation of discrete-time difference equations for band-pass and notch filters.

## 3. Repository structure
* `/MATLAB_Simulations`: Contains the `.m` scripts used to simulate the audio filters, generate spectrograms, and calculate frequency responses.
* `/CCS_Embedded`: Contains the Code Composer Studio workspace.
  * `main.c`: **Core application logic** containing the DSP processing loop, button polling, and display updating.
  
* **Board support package (BSP) & hardware drivers:** The following files are from the Texas Instruments SDK, used to abstract the low-level registers:
    * **Audio codec (TLV320AIC3204):** `aic3204.c`, `aic3204_init.c`, and `stereo.c` (handles I2S data streaming and I2C configuration).
    * **User interface & GPIO:** `oled5515.c` (I2C OLED display driver), `pushbuttons5515.c` (hardware button polling), and `usbstk5515_led.c` (board LEDs).
    * **System control & clocking:** `PLL.c` (phase-locked loop initialization to configure the DSP clock to 120MHz).
    * **Chip support library (CSL):** `usbstk5515_i2c.c`, `usbstk5515_gpio.c`, and the `csl_*.h` / `cslr_*.h` header files providing the direct memory-mapped register definitions.

## 4. System architecture & operation
The system captures stereo audio input from the microphone/line-in, converts it to mono, and processes it sample-by-sample through discrete difference equations.

![eZdsp C5515 hardware board](images/hardware_board.png)
*Figure 1: Texas Instruments TMS320C5515 eZdsp USB stick used for real-time processing.*

### Wah-wah implementation
Achieved by sweeping the center frequency ($f_c$) of a band-pass filter between 300Hz and 3000Hz using a low-frequency oscillator.

![Wah-wah block diagram](images/wahwah_block_diagram.png)
*Figure 2: Signal flow diagram for the Wah-wah effect blending original and band-pass filtered signals.*

### Phaser implementation
Achieved using an all-pass filter configured as a notch filter, moving the center frequency over time to create a sweeping "whoosh" sound.

![Phaser spectrogram](images/matlab_spectrogram.png)
*Figure 3: MATLAB simulation spectrogram showing the frequency response sweep of the phaser effect over time.*


