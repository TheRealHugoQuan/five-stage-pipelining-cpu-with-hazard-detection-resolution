module ex_me( // Define the start of the EX to ME pipeline register module
    input clk, // Input port: The system clock signal that drives the D-Flip-Flops
    input rst, // Input port: The active-high reset signal to reboot the CPU
    input flush, // Input port: The signal from NEXT_PC to wipe the register if a branch is taken

    // --- INPUTS FROM THE EXECUTE (EX) STAGE ---
    input ex_aluOut_WB_memOut, // Input: Control signal choosing ALU math or RAM data for Writeback
    input ex_writeReg, // Input: Control signal enabling the CPU to save data to the Register File
    input [31: 0] ex_outAlu, // Input: The 32-bit math answer just calculated by the ALU
    input [31: 0] ex_rs2Data, // Input: The data that needs to be stored in RAM (for Store instructions)
    input [4: 0] ex_rd, // Input: The 5-bit address of the destination register
    input [4: 0] ex_rs2, // Input: The 5-bit address of Source Register 2 (Used by ME for forwarding)
    
    input [1: 0] ex_writeMem, // Input: Control signal setting the size of the RAM write (Word/Half/Byte)
    input [2: 0] ex_readMem, // Input: Control signal setting the size and sign of the RAM read
    
    input [1: 0] ex_pcImm_NEXTPC_rs1Imm, // Input: Control signal selecting the jump target type
    input ex_conditionBranch, // Input: 1-bit flag from ALU that is HIGH if a branch condition was met
    input [31: 0] ex_pcImm, // Input: The calculated PC + Immediate jump target address
    input [31: 0] ex_rs1Imm, // Input: The calculated rs1 + Immediate jump target address (for JALR)
    

    // --- OUTPUTS TO THE MEMORY (ME) STAGE ---
    output reg me_aluOut_WB_memOut, // Output register: Holds the Writeback MUX control for the ME stage
    output reg me_writeReg, // Output register: Holds the Register Write Enable for the ME stage
    output reg [1: 0] me_writeMem, // Output register: Holds the RAM Write Enable for the ME stage
    output reg [2: 0] me_readMem, // Output register: Holds the RAM Read Enable for the ME stage
    output reg [1: 0] me_pcImm_NEXTPC_rs1Imm, // Output register: Holds the jump selector for the ME stage
    output reg me_conditionBranch, // Output register: Holds the branch condition flag for the ME stage
    output reg [31: 0] me_pcImm, // Output register: Holds the PC+Imm jump address for the ME stage
    output reg [31: 0] me_rs1Imm, // Output register: Holds the rs1+Imm jump address for the ME stage
    output reg [31: 0] me_outAlu, // Output register: Holds the ALU math result for the ME stage
    output reg [31: 0] me_rs2Data, // Output register: Holds the Store data for the ME stage
    output reg [4: 0] me_rd, // Output register: Holds the destination register address for the ME stage
    output reg [4: 0] me_rs2 // Output register: Holds the source 2 register address for the ME stage
); // End of the port declaration list

always @(posedge clk) begin // Trigger this entire block ONLY when the clock wire goes from 0 to 1
    if(rst || flush) begin // Check if the system is resetting OR if we need to squash ghost code
        me_aluOut_WB_memOut <= 1'b0; // Reset the Writeback MUX control to default 0
        me_writeReg <= 1'b0; // CRITICAL: Disable Register Writes so the flushed bubble does no harm!
        me_writeMem <= 2'b00; // CRITICAL: Disable RAM Writes so the flushed bubble doesn't corrupt memory!
        me_readMem <= 3'b000; // Disable RAM Reads to save power
        me_pcImm_NEXTPC_rs1Imm <= 2'b00; // Reset the jump target selector to default
        me_conditionBranch <= 1'b0; // Clear the branch condition flag to false
        me_pcImm <= 32'd0; // Wipe the PC+Imm jump address wire to all zeros
        me_rs1Imm <= 32'd0; // Wipe the rs1+Imm jump address wire to all zeros
        me_outAlu <= 32'd0; // Wipe the ALU math result wire to all zeros
        me_rs2Data <= 32'd0; // Wipe the RAM Store data wire to all zeros
        me_rd <= 5'd0; // Reset the destination register address to x0 (the hardwired zero register)
        me_rs2 <= 5'd0; // Reset the source 2 register address to x0
    end else begin // If we are NOT flushing or resetting, execute normal pipeline flow
        me_aluOut_WB_memOut <= ex_aluOut_WB_memOut; // Copy Writeback MUX control into the flip-flop
        me_writeReg <= ex_writeReg; // Copy Register Write Enable into the flip-flop
        me_writeMem <= ex_writeMem; // Copy RAM Write Enable into the flip-flop
        me_readMem <= ex_readMem; // Copy RAM Read Enable into the flip-flop
        me_pcImm_NEXTPC_rs1Imm <= ex_pcImm_NEXTPC_rs1Imm; // Copy jump selector into the flip-flop
        me_conditionBranch <= ex_conditionBranch; // Copy branch condition flag into the flip-flop
        me_pcImm <= ex_pcImm; // Copy the calculated PC+Imm target into the flip-flop
        me_rs1Imm <= ex_rs1Imm; // Copy the calculated rs1+Imm target into the flip-flop
        me_outAlu <= ex_outAlu; // Copy the ALU math result into the flip-flop
        me_rs2Data <= ex_rs2Data; // Copy the data meant for RAM into the flip-flop
        me_rd <= ex_rd; // Copy the destination register address into the flip-flop
        me_rs2 <= ex_rs2; // Copy the rs2 address into the flip-flop (needed by Forwarding Unit)
    end // End of the normal operation block
end // End of the clocked sequential logic block

endmodule // End of the EX/ME module definition