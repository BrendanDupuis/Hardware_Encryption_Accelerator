# Hardware Encryption Accelerator

An FPGA-based AES-128 encryption and decryption accelerator implemented in VHDL on the Digilent Zybo Z7-10 development board. The system implements the Advanced Encryption Standard (AES) in Counter Mode (CTR), utilizing a pipelined hardware architecture to efficiently process multiple blocks of data.

The accelerator integrates the programmable logic (PL) and processing system (PS) of the Zynq-7000 SoC through a custom AXI4-Lite peripheral, allowing users to interact with the hardware encryption engine through a UART terminal.

## Features

- AES-128 encryption and decryption using Counter Mode (CTR).
- Fully pipelined, 10-round AES encryption architecture.
- Support for messages of up to 255 bytes.
- Hardware-based pseudorandom nonce generation.
- Automatic AES round key generation.
- Custom AXI4-Lite interface for hardware/software communication.
- Interactive UART terminal interface.
- Push-button-controlled encryption and decryption.
- Hardware clock cycle measurements for nonce generation, encryption, and decryption.

## System Architecture

The system is divided into two primary components: the hardware encryption accelerator implemented in the programmable logic and the software interface running on the ARM Cortex-A9 processor.

```text
                 Computer / PuTTY
                        |
                       UART
                        |
              Zynq Processing System
                  C Application
                        |
                    AXI4-Lite
                        |
              Custom UART_Comms IP
                        |
                AES State Machine
                   /          \
                 PRNG        AES-CTR
                               |
                        AES Keystream
                               |
                     Pipelined AES Rounds
```

### Hardware Implementation

The encryption accelerator is implemented in VHDL and consists of several independent modules.

| Module | Description |
|---|---|
| AES_Library | Defines shared data types, constants, substitution tables, and encryption parameters. |
| AES_Functions | Implements AES transformations and round key generation. |
| AES_Keystream | Implements the pipelined AES encryption architecture used to generate keystream blocks. |
| AES_CTR | Manages counter blocks and performs encryption and decryption through XOR operations. |
| PRNG | Generates a pseudorandom nonce for encryption through ring oscillators. |
| AES_State_Machine | Coordinates nonce generation, encryption, decryption, and performance measurements. |
| UART_Comms | Provides the AXI4-Lite interface between the processing system and the hardware accelerator. |

### AES-128 Counter Mode

Counter Mode operates by encrypting a combination of a nonce and an incrementing counter to generate a keystream. Each resulting keystream block is XORed with the corresponding block of plaintext to produce ciphertext.

```text
Keystream[i]  = AES(Key, Nonce || Counter[i])

Ciphertext[i] = Plaintext[i] XOR Keystream[i]

Plaintext[i]  = Ciphertext[i] XOR Keystream[i]
```

Since encryption and decryption utilize the same XOR operation, both operations can be performed using the same AES hardware architecture.

The pipelined implementation allows consecutive counter blocks to enter the AES pipeline on successive clock cycles, improving throughput compared to an architecture that processes each block sequentially.

### Hardware/Software Communication

Communication between the ARM processor and the encryption accelerator is implemented using a custom 16-register AXI4-Lite peripheral.

The software application transfers message data into the programmable logic, initiates encryption or decryption, monitors the hardware status, and retrieves the resulting message.

| Register | Offset | Description |
|---|---|---|
| 0 | 0x00 | Control |
| 1 | 0x04 | Status |
| 2 | 0x08 | Message length |
| 3 | 0x0C | Message index |
| 4 | 0x10 | Input data |
| 5 | 0x14 | Output data |
| 6 | 0x18 | Nonce — lower 32 bits |
| 7 | 0x1C | Nonce — middle 32 bits |
| 8 | 0x20 | Nonce — upper 32 bits |
| 9 | 0x24 | Nonce generation clock cycles |
| 10 | 0x28 | Encryption clock cycles |
| 11 | 0x2C | Decryption clock cycles |
| 12–15 | 0x30–0x3C | Reserved |

### Software Implementation

The software application is written in C and runs on the ARM Cortex-A9 processor using AMD Vitis.

The application is responsible for:

- Receiving plaintext through UART.
- Transferring message data to the hardware accelerator.
- Monitoring push-button inputs through AXI GPIO.
- Initiating encryption and decryption.
- Retrieving ciphertext, plaintext, and nonce values.
- Displaying hardware performance measurements.

All AES encryption and decryption operations are performed in the programmable logic rather than by the ARM processor.

## Hardware and Software Requirements

| Component | Specification |
|---|---|
| Development Board | Digilent Zybo Z7-10 |
| SoC | Xilinx Zynq-7000 |
| Processor | ARM Cortex-A9 |
| Hardware Description Language | VHDL |
| Software Language | C |
| FPGA Design Software | Vivado 2023.2 |
| Embedded Development Software | Vitis 2023.2 |
| Terminal Application | PuTTY |
| Accelerator Clock Frequency | 100 MHz |
| UART Baud Rate | 115200 |


### UART Configuration

Configure PuTTY using the following serial settings:

| Setting | Value |
|---|---|
| Connection Type | Serial |
| Baud Rate | 115200 |
| Data Bits | 8 |
| Stop Bits | 1 |
| Parity | None |
| Flow Control | None |

### User Operation

1. Enter a plaintext message into the UART terminal.
2. Press Enter to submit the message.
3. Press **BTN3** to encrypt the message.
4. View the generated ciphertext, nonce, and performance measurements.
5. Press **BTN2** to decrypt the ciphertext.
6. View the recovered plaintext and decryption performance measurements.

The process can be repeated without restarting the application.

## Performance Measurements

The accelerator includes hardware counters to measure the number of clock cycles required for:

- Nonce generation
- AES encryption
- AES decryption

At an accelerator clock frequency of 100 MHz, each clock cycle corresponds to 10 nanoseconds.

```text
Execution Time (ns) = Clock Cycles × 10
```

These measurements characterize
