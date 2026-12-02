#include "xil_io.h"
#include "xil_printf.h"
#include "xil_types.h"
#include "xuartps_hw.h"
#include "sleep.h"

#define UART_BASE_ADDR  0xE0001000
#define AES_BASE_ADDR   0x43C00000
#define GPIO_BASE_ADDR  0x41200000

#define MAX_MESSAGE_LENGTH 255
#define CLOCK_FREQUENCY 100000000

//slave register offsets to get out stuff to print 
#define AES_CONTROL         0x00
#define AES_STATUS          0x04
#define AES_LENGTH          0x08
#define AES_INDEX           0x0C
#define AES_INPUT           0x10
#define AES_OUTPUT          0x14
#define AES_NONCE_LOW       0x18
#define AES_NONCE_MID       0x1C
#define AES_NONCE_HIGH      0x20
#define AES_NONCE_CYCLES    0x24
#define AES_ENCRYPT_CYCLES  0x28
#define AES_DECRYPT_CYCLES  0x2C

//ctrl register bits
#define ENCRYPT     0x01
#define DECRYPT     0x02

//status register bits
#define BUSY        0x01
#define DONE        0x02
#define NONCE_VALID 0x04
//buttons
#define BTN2 0x04
#define BTN3 0x08


// Receive the plaintext from the UART one character at a time
// until the user presses Enter.
int read_input(u8 *message){
    int length = 0;
    u8 character;

    while (1){
        character = XUartPs_RecvByte(UART_BASE_ADDR);
        if (character == '\r' || character == '\n'){
            xil_printf("\r\n");
            break;
        }

        //backspace
        if (character == 8 || character == 127){
            if (length > 0){
                length--;
                xil_printf("\b \b");
            }
        }
        else if (length < MAX_MESSAGE_LENGTH){
            message[length] = character;
            length++;

            //live display as typing
            XUartPs_SendByte(UART_BASE_ADDR, character);
        }
    }
    return length;
}


void write_message(u8 *message, int length){
    Xil_Out32(AES_BASE_ADDR + AES_LENGTH, length);
    for (int i = 0; i < length; i++){
        Xil_Out32(AES_BASE_ADDR + AES_INDEX, i);
        Xil_Out32(AES_BASE_ADDR + AES_INPUT, message[i]);
    }
}


void read_message(u8 *message, int length){
    //read user input
    for (int i = 0; i < length; i++){
        Xil_Out32(AES_BASE_ADDR + AES_INDEX, i);
        message[i] = (u8)Xil_In32(AES_BASE_ADDR + AES_OUTPUT);
    }
}


//wait for btn3/2
void wait_for_button(u32 button){
    //wait for previous button press to be released
    while (Xil_In32(GPIO_BASE_ADDR) & button);

    //wait for button to be pressed
    while (!(Xil_In32(GPIO_BASE_ADDR) & button));

    usleep(20000); //debounce

    //wait for the button to be released
    while (Xil_In32(GPIO_BASE_ADDR) & button);

    usleep(20000); //debounce
}



void run_aes(u32 command){
    u32 status;

    //make sure AES is not currently busy (check register)
    while (Xil_In32(AES_BASE_ADDR + AES_STATUS) & BUSY);
    //start encryption or decryption (same command through aes-ctr)
    Xil_Out32(AES_BASE_ADDR + AES_CONTROL, command);
    //wait until AES is finished
    while (!(Xil_In32(AES_BASE_ADDR + AES_STATUS) & DONE));
}


void print_hex(u8 *message, int length){
    const char hex[] = "0123456789ABCDEF";
    for (int i = 0; i < length; i++){
        xil_printf("%c%c ",hex[message[i] >> 4],hex[message[i] & 0x0F]);
    }
    xil_printf("\r\n");
}


//display the decrypted message as plaintext.
void print_plaintext(u8 *message, int length){
    for (int i = 0; i < length; i++){
        XUartPs_SendByte(UART_BASE_ADDR, message[i]);
    }
    xil_printf("\r\n");
}

void print_nonce(){
    //nonce is too big to fit in one slave register so it consists of low mid and high, combine and print all out
    u32 nonce_low;
    u32 nonce_mid;
    u32 nonce_high;

    nonce_low = Xil_In32(AES_BASE_ADDR + AES_NONCE_LOW);
    nonce_mid = Xil_In32(AES_BASE_ADDR + AES_NONCE_MID);
    nonce_high = Xil_In32(AES_BASE_ADDR + AES_NONCE_HIGH);

    xil_printf("Nonce: %08x%08x%08x\r\n",nonce_high, nonce_mid, nonce_low);
}


void print_cycles(char *name, u32 cycles){
    u32 execution_time;
    execution_time = cycles * (1000000000 / CLOCK_FREQUENCY);
    xil_printf("%s: %u clock cycles\r\n", name, cycles);
    xil_printf("Execution time: %u ns\r\n", execution_time);
}


int main()
{
    u8 plaintext[MAX_MESSAGE_LENGTH];
    u8 ciphertext[MAX_MESSAGE_LENGTH];
    u8 decrypted[MAX_MESSAGE_LENGTH];

    int length;

    //configure axi gpio input
    Xil_Out32(GPIO_BASE_ADDR + 0x04, 0xFFFFFFFF);

    xil_printf("\r\n");
    xil_printf("AES-128 CTR Hardware Accelerator\r\n");
    xil_printf("Created By:\r\n");    
    xil_printf("Brendan Dupuis and Enzo Mclauchlin\r\n");
    xil_printf("--------------------------------\r\n");

    while (1){
        xil_printf("\r\nEnter plaintext: ");
        length = read_input(plaintext);
        if (length == 0){
            continue;
        }

        //send to fpga
        write_message(plaintext, length);

        //wait on btn3 (encrypt)
        xil_printf("Press BTN3 to encrypt.\r\n");
        wait_for_button(BTN3);

        //encrypt then display
        run_aes(ENCRYPT);
        read_message(ciphertext, length);
        xil_printf("\r\nCiphertext: ");
        print_hex(ciphertext, length);

        //display nonce, and cycles to gen
        print_nonce();
        print_cycles("Nonce generation",Xil_In32(AES_BASE_ADDR + AES_NONCE_CYCLES));
        print_cycles("Encryption",Xil_In32(AES_BASE_ADDR + AES_ENCRYPT_CYCLES));

        //transfer the ciphertext to FPGA
        write_message(ciphertext, length);

        // Wait for btn2 pressed
        xil_printf("\r\nPress BTN2 to decrypt.\r\n");
        wait_for_button(BTN2);

        //decrypt ciphertext and display plaintext and cycles to complete
        run_aes(DECRYPT);
        read_message(decrypted, length);
        xil_printf("\r\nDecrypted message: ");
        print_plaintext(decrypted, length);
        print_cycles("Decryption",Xil_In32(AES_BASE_ADDR + AES_DECRYPT_CYCLES));

        xil_printf("--------------------------------\r\n");
    }
    return 0;
}