module controller(
    // --- INPUTS: Sliced from the raw instruction in id.v ---
    input [6: 0] opcode,
    input [2: 0] func3,
    input [6: 0] func7,

    // --- OUTPUTS: The Control Signals for the Datapath ---
    output reg [4: 0] aluc,               // Tells the ALU what math to perform
    output reg aluOut_WB_memOut,          // WB MUX: 0 = ALU Math, 1 = RAM Data
    output reg rs1Data_EX_PC,             // ALU Top MUX: 0 = rs1, 1 = PC
    output reg [1: 0] rs2Data_EX_imm32_4, // ALU Bot MUX: 00 = rs2, 01 = imm, 10 = 4
    output reg write_reg,                 // 1 = Save to Register File
    output reg [1: 0] write_mem,          // RAM Write: 00=Off, 01=Word, 10=Half, 11=Byte
    output reg [2: 0] read_mem,           // RAM Read Format
    output reg [2: 0] extOP,              // Immediate Formatter Type
    output reg [1: 0] pcImm_NEXTPC_rs1Imm // Jump Target MUX: 00=PC+4, 01=PC+imm, 10=rs1+imm
);

always @(*) begin
    // =================================================================
    // DEFAULT ASSIGNMENTS (CRITICAL TO PREVENT LATCHES!)
    // If an opcode isn't recognized, default to doing absolutely nothing.
    // =================================================================
    aluc                = 5'b00000;
    aluOut_WB_memOut    = 0;
    rs1Data_EX_PC       = 0;
    rs2Data_EX_imm32_4  = 2'b00;
    write_reg           = 0;       // Do NOT corrupt registers
    write_mem           = 2'b00;   // Do NOT corrupt RAM
    read_mem            = 3'b000;
    extOP               = 3'b000;
    pcImm_NEXTPC_rs1Imm = 2'b00;   // Default to normal PC + 4

    // =================================================================
    // THE MASTER DICTIONARY
    // =================================================================
    case (opcode)
        // -------------------------------------------------------------
        // LUI (Load Upper Immediate)
        // -------------------------------------------------------------
        7'b0110111:begin
            write_reg = 1;                  // We are saving a result
            aluOut_WB_memOut = 0;           // Save the ALU's answer
            rs1Data_EX_PC = 0;              // (Doesn't matter, we only use B)
            rs2Data_EX_imm32_4 = 2'b01;     // Feed the Immediate into ALU B
            extOP = 3'b001;                 // U-Type Immediate
            // ALU just passes input B through
        end

        // -------------------------------------------------------------
        // AUIPC (Add Upper Immediate to PC)
        // -------------------------------------------------------------
        7'b0010111:begin
            write_reg = 1;
            aluOut_WB_memOut = 0;
            rs1Data_EX_PC = 1;              // Route PC into ALU A
            rs2Data_EX_imm32_4 = 2'b01;     // Route Immediate into ALU B
            aluc = 5'b00000;                // Tell ALU to ADD them
            extOP = 3'b001;                 // U-Type Immediate
        end

        // -------------------------------------------------------------
        // JAL (Jump and Link)
        // -------------------------------------------------------------
        7'b1101111:begin
            write_reg = 1;                  // Save return address
            rs1Data_EX_PC = 1;              // Route PC into ALU A
            rs2Data_EX_imm32_4 = 2'b11;     // Route constant '4' into ALU B
            aluc = 5'b00000;                // ALU calculates PC + 4 to save it!
            
            pcImm_NEXTPC_rs1Imm = 2'b01;    // Tell PC MUX to jump to PC+imm
            extOP = 3'b100;                 // J-Type Immediate
        end

        // -------------------------------------------------------------
        // JALR (Jump and Link Register)
        // -------------------------------------------------------------
        7'b1100111:begin
            write_reg = 1;
            rs1Data_EX_PC = 1;   // Route PC into ALU A
            rs2Data_EX_imm32_4 = 2'b11;  // Route constant '4' into ALU B
            aluc = 5'b01010;                // (Looks like a specific bypass or add logic in your ALU)
            
            pcImm_NEXTPC_rs1Imm = 2'b10;    // Tell PC MUX to jump to rs1+imm
            extOP = 3'b000;                 // I-Type Immediate
        end

        // -------------------------------------------------------------
        // B-TYPE (Branches: beq, bne, blt, bge...)
        // -------------------------------------------------------------
        7'b1100011:begin
            write_reg = 0;                  // Branches don't save math results
            rs1Data_EX_PC = 0;              // Route rs1 into ALU A
            rs2Data_EX_imm32_4 = 2'b00;     // Route rs2 into ALU B
            extOP = 3'b011;                 // B-Type Immediate (For the dedicated PC Adder)
            
            // Check func3 to see exactly WHICH branch comparison the ALU needs to do
            case (func3)
                3'b000: aluc = 5'b01011; // beq
                3'b001: aluc = 5'b01100; // bne
                3'b100: aluc = 5'b01101; // blt
                3'b101: aluc = 5'b01110; // bge
                3'b110: aluc = 5'b01111; // bltu
                3'b111: aluc = 5'b10000; // bgeu
                default: aluc = 5'b00000; 
            endcase
        end

        // -------------------------------------------------------------
        // L-TYPE (Loads: lw, lh, lb...)
        // -------------------------------------------------------------
        7'b0000011:begin
            write_reg = 1;                  // We are fetching data to save
            aluOut_WB_memOut = 1;           // CRITICAL: Flip WB MUX to grab RAM data, not ALU math!
            rs1Data_EX_PC = 0;              // Route rs1 (Base Address) to ALU A
            rs2Data_EX_imm32_4 = 2'b01;     // Route imm (Offset) to ALU B
            aluc = 5'b00000;                // ALU ADDs them to calculate memory address
            extOP = 3'b000;                 // I-Type Immediate
            
            // Check func3 to see how much data to load
            case (func3)
                3'b010: read_mem = 3'b001; // lw (Word)
                3'b001: read_mem = 3'b110; // lh (Halfword)
                3'b000: read_mem = 3'b111; // lb (Byte)
                3'b100: read_mem = 3'b011; // lbu (Unsigned Byte)
                3'b101: read_mem = 3'b010; // lhu (Unsigned Halfword)
                default: read_mem = 3'b000;
            endcase
        end

        // -------------------------------------------------------------
        // S-TYPE (Stores: sw, sh, sb)
        // -------------------------------------------------------------
        7'b0100011:begin
            write_reg = 0;                  // Do NOT save anything to registers
            rs1Data_EX_PC = 0;              // Base Address
            rs2Data_EX_imm32_4 = 2'b01;     // Offset
            aluc = 5'b00000;                // ALU calculates memory address
            extOP = 3'b010;                 // S-Type Immediate
            
            // Check func3 to see how much data to write to RAM
            case (func3)
                3'b010: write_mem = 2'b01; // sw (Word)
                3'b001: write_mem = 2'b10; // sh (Halfword)
                3'b000: write_mem = 2'b11; // sb (Byte)
                default: write_mem = 2'b00;
            endcase
        end

        // -------------------------------------------------------------
        // I-TYPE MATH (addi, slti, slli...)
        // -------------------------------------------------------------
        7'b0010011:begin
            write_reg = 1;
            rs1Data_EX_PC = 0;              // ALU A = rs1
            rs2Data_EX_imm32_4 = 2'b01;     // ALU B = Immediate
            extOP = 3'b000;                 // I-Type Immediate
            
            case (func3)
                3'b000: aluc = 5'b00000; // addi
                3'b010: aluc = 5'b00110; // slti
                3'b011: aluc = 5'b00111; // sltiu
                3'b100: aluc = 5'b00100; // xori
                3'b110: aluc = 5'b00011; // ori
                3'b111: aluc = 5'b00010; // andi
                3'b001: aluc = 5'b00101; // slli
                3'b101: begin
                    // func7[5] distinguishes between logical (srl) and arithmetic (sra) shifts
                    if(func7[5]) begin
                        extOP = 3'b101;
                        aluc = 5'b01001; // srai
                    end
                    else aluc = 5'b01000; // srli
                end
                default: aluc = 5'b00000;
            endcase
        end

        // -------------------------------------------------------------
        // R-TYPE MATH (add, sub, or, and...)
        // -------------------------------------------------------------
        7'b0110011:begin
            write_reg = 1;
            rs1Data_EX_PC = 0;              // ALU A = rs1
            rs2Data_EX_imm32_4 = 2'b00;     // ALU B = rs2
            extOP = 3'b111;                 // (Ignored, no immediate)
            
            case (func3)
                3'b000: begin
                    // func7[5] distinguishes between ADD and SUB
                    if(func7[5]) aluc = 5'b00001; // sub
                    else         aluc = 5'b00000; // add
                end
                3'b110: aluc = 5'b00011; // or
                3'b111: aluc = 5'b00010; // and
                3'b100: aluc = 5'b00100; // xor
                3'b001: aluc = 5'b00101; // sll
                3'b010: aluc = 5'b00110; // slt
                3'b011: aluc = 5'b00111; // sltu
                3'b101: begin
                    if(func7[5]) aluc = 5'b01001; // sra
                    else         aluc = 5'b01000; // srl
                end 
                default: aluc = 5'b00000;
            endcase
        end
    endcase
end

endmodule