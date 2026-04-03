module forward_unit(
    // --- SIGNALS FROM OLDER INSTRUCTIONS (The "Future" Data) ---
    input me_writeReg,      // Is the instruction in the Memory stage planning to write?
    input wb_writeReg,      // Is the instruction in the Writeback stage planning to write?
    input [4: 0] me_rd,     // The destination register of the ME stage instruction
    input [4: 0] wb_rd,     // The destination register of the WB stage instruction
    
    // --- SIGNALS FROM CURRENT INSTRUCTION (The "Present" Needs) ---
    input [4: 0] ex_rs1,    // The Source 1 register the ALU currently needs
    input [4: 0] ex_rs2,    // The Source 2 register the ALU currently needs
    input [4: 0] me_rs2,    // The Source 2 register the RAM currently needs (For Store instructions)

    // --- OUTPUT MUX CONTROLS (The Track Switches) ---
    output reg [1: 0] ex_forwardA, // Controls ALU Input A MUX
    output reg [1: 0] ex_forwardB, // Controls ALU Input B MUX
    output reg me_forwardC         // Controls Data Memory Write MUX
);

always @(*) begin
    // =========================================================================
    // 1. THE DEFAULTS (No Hazards)
    // =========================================================================
    // If no collisions are detected, use the standard data that was pulled 
    // from the Register File.
    ex_forwardA = 2'b00; // 00: Normal Register Data
    ex_forwardB = 2'b00; // 00: Normal Register Data
    me_forwardC = 1'b0;  // 0: Normal Register Data

    // =========================================================================
    // 2. WB STAGE FORWARDING (Instruction is 2 cycles ahead)
    // =========================================================================
    // Check if the WB stage is writing to a valid register (not x0) 
    // AND if that register matches what the ALU needs right now.
    if(wb_writeReg && (wb_rd != 5'd0) && (wb_rd == ex_rs1)) begin
        ex_forwardA = 2'b10; // 10: Grab data from the WB stage wire!
    end

    if(wb_writeReg && (wb_rd != 5'd0) && (wb_rd == ex_rs2)) begin
        ex_forwardB = 2'b10; // 10: Grab data from the WB stage wi
    end

    // =========================================================================
    // 3. ME STAGE FORWARDING (Instruction is 1 cycle ahead)
    // =========================================================================
    // Check if the ME stage is writing to a valid register. 
    // NOTE: Because this is written AFTER the WB check, if both ME and WB are 
    // writing to the same register, this ME check will OVERWRITE the WB check!
    if(me_writeReg && (me_rd != 5'd0) && (me_rd == ex_rs1)) begin
        ex_forwardA = 2'b01; // 01: Grab data directly from the ALU's output wire in the ME stage!
    end

    if(me_writeReg && (me_rd != 5'd0) && (me_rd == ex_rs2)) begin
        ex_forwardB = 2'b01; // 01: Grab data directly from the ALU's output wire in the ME stage!
    end

    // =========================================================================
    // 4. THE STORE DATA BYPASS (lw -> sw hazard)
    // =========================================================================
    // If the WB stage is writing to a register (e.g., finishing a Load),
    // and the ME stage wants to Store that EXACT same register to RAM.
    if(wb_writeReg && (wb_rd != 5'd0) && (wb_rd == me_rs2)) begin
        me_forwardC = 1'b1;  // 1: Grab data from WB stage and send straight into RAM data port!
    end
end

endmodule