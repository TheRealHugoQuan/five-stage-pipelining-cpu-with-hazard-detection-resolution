# 5-Stage Pipelined RISC-V CPU

![Architecture](https://img.shields.io/badge/Architecture-RISC--V%20(32--bit)-blue)
![Language](https://img.shields.io/badge/Language-Verilog%20HDL-orange)
![Tools](https://img.shields.io/badge/Tools-Xilinx%20Vivado-green)
![Status](https://img.shields.io/badge/Status-Verified-brightgreen)

A custom-built, 32-bit RISC-V microprocessor engineered entirely from scratch in Verilog. This project implements a classic 5-stage instruction pipeline (Fetch, Decode, Execute, Memory, Writeback) and features custom mitigation hardware for Data, Load-Use, and Control hazards.

## 📌 Project Overview
The goal of this project was to transition from a basic single-cycle architecture to a high-performance pipelined processor capable of executing multiple instructions simultaneously. It encompasses a complete hardware ecosystem, including a robust ALU, instruction/data memory modules, pipeline registers, and advanced routing networks to maintain strict architectural accuracy and data integrity.

## 🚀 Core Features & Hazard Mitigations

Implementing a 5-stage pipeline introduces severe timing and state conflicts. This CPU features three highly specialized control units to govern pipeline traffic and resolve physical silicon limitations:

### 1. Data Forwarding Unit (The "Time Machine")
Resolves **Data Hazards** where an instruction requires a variable that a preceding instruction has calculated but not yet written to the Register File.
* **Bypass Network:** Dynamically routes fresh data directly from the Memory (ME) or Writeback (WB) stages into the ALU.
* **Double-Hazard Priority Lock:** If both ME and WB stages have the required data, strict priority is given to the ME stage to ensure the most recent data is used.
* **x0 Hardware Lock:** Explicitly ignores requests to forward register `x0`, respecting the RISC-V physical ground rule.

### 2. Hazard Detection Unit (The "Brakes")
Resolves **Load-Use Hazards** where an instruction needs data from RAM, but the physical RAM chip requires a full clock cycle to retrieve it (rendering data-forwarding impossible).
* **Predictive Radar:** Sits in the Decode stage and scans the Execute stage for Load (`lw`) instructions.
* **Pipeline Stall:** Physically freezes the Program Counter (`PC_Write = 0`) and the IF/ID pipeline wall.
* **Bubble Injection:** Forces the control multiplexer to inject a NOP (Bubble) into the Execute stage, successfully buying the RAM one cycle of time without dropping instructions.

### 3. Branch Flush Logic (Control Flow)
Resolves **Control Hazards** caused by branch instructions (`BEQ`, `BLT`, etc.).
* Evaluates branch conditions natively within the ALU. 
* If a branch is taken, the `next_pc` module recalculates the execution path and asynchronously fires a `FLUSH` signal to incinerate incorrect instructions already fetched into the pipeline.

## 🧠 Integrated ALU Architecture
The core mathematical engine supports:
* Standard arithmetic and logical operations (`ADD`, `SUB`, `AND`, `OR`, `XOR`).
* Native bitwise shifts (Logical Left/Right) and **Arithmetic Shifts** (`SRA`) that perfectly preserve the sign bit.
* Unified branch condition calculations (Signed and Unsigned).
* **JALR LSB Clearing:** Hardware-level trick to
