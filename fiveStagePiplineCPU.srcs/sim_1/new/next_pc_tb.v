`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 03/28/2026 09:45:11 PM
// Design Name: 
// Module Name: next_pc_tb
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module next_pc_tb();

    // Inputs (We use 'reg' so we can manually change these in our test script)
    reg [1: 0] pcImm_NEXTPC_rs1Imm; // The MUX selector from the Controller
    reg condition_branch;            // The True/False flag from the ALU
    reg [31: 0] pcImm;              // The calculated Relative Target (PC + imm)
    reg [31: 0] rs1Imm;             // The calculated Absolute Target (rs1 + imm)
    reg [31: 0] pc4;  // The default next line of code

    // Outputs (We use 'wire' to observe what the module spits out)
    wire [31: 0] next_pc;       // The final address the PC should jump to
    wire flush;                     // The emergency brake to wipe the pipeline
    
    next_pc next_pc_tb(
        .pcImm_NEXTPC_rs1Imm(pcImm_NEXTPC_rs1Imm),
        .condition_branch(condition_branch),
        .pcImm(pcImm),
        .rs1Imm(rs1Imm),
        .pc4(pc4),
        .next_pc(next_pc),
        .flush(flush)
    );
    
    // =========================================================================
    // 3. THE STIMULUS (The Test Script)
    // =========================================================================
    initial begin
        // --- Setup Console Printing ---
        // $monitor acts like a live camera. Every time ANY variable changes, 
        // it prints a formatted string to the Vivado Tcl Console.
        $monitor("Time: %0t | MUX: %b | BranchMet: %b || TARGET OUT: %0d | FLUSH: %b", 
                 $time, pcImm_NEXTPC_rs1Imm, condition_branch, next_pc, flush);

        // ---------------------------------------------------------------------
        // TEST CASE 1: Normal Execution (No jumps, just go to PC+4)
        // ---------------------------------------------------------------------
        $display("\n--- TEST 1: Normal Execution ---");
        pcImm_NEXTPC_rs1Imm = 2'b00; // 00 means default PC + 4
        condition_branch     = 1'b0;  // No branch conditions met
        pcImm               = 32'd1000; // Garbage data (should be ignored)
        rs1Imm              = 32'd2000; // Garbage data (should be ignored)
        pc4   = 32'd104;  // We expect the output to be 104
        #10; // Wait 10 nanoseconds for the circuits to stabiliz
        
        // ---------------------------------------------------------------------
        // TEST CASE 2: Unconditional Jump (JAL)
        // ---------------------------------------------------------------------
        $display("\n--- TEST 2: JAL (Jump and Link) ---");
        pcImm_NEXTPC_rs1Imm = 2'b01; // 01 means Relative Jump (PC + imm)
        condition_branch     = 1'b1;  // Unconditional jumps always force this high
        pcImm               = 32'd500;  // The target address is 500!
        rs1Imm              = 32'd2000; // Should be ignored
        pc4   = 32'd108;  
        #10;
        
        // ---------------------------------------------------------------------
        // TEST CASE 3: Function Return (JALR)
        // ---------------------------------------------------------------------
        $display("\n--- TEST 3: JALR (Function Return) ---");
        pcImm_NEXTPC_rs1Imm = 2'b10; // 10 means Absolute Jump (rs1 + imm)
        condition_branch     = 1'b1;  // Unconditional jumps force this high
        pcImm               = 32'd500;  // Should be ignored
        rs1Imm              = 32'd4096; // The return address is 4096!
        pc4   = 32'd112;  
        #10;

        // ---------------------------------------------------------------------
        // TEST CASE 4: Branch Condition NOT Met
        // ---------------------------------------------------------------------
        $display("\n--- TEST 4: Branch NOT Taken ---");
        pcImm_NEXTPC_rs1Imm = 2'b01; // The instruction IS a branch (Relative Target)...
        condition_branch     = 1'b0;  // ...BUT the ALU said the if-statement was False!
        pcImm               = 32'd800;  // Target is 800, but we shouldn't take it.
        rs1Imm              = 32'd2000; 
        pc4   = 32'd116;  // We expect output to fall back to 116
        #10;

        // ---------------------------------------------------------------------
        // TEST CASE 5: Branch Condition MET
        // ---------------------------------------------------------------------
        $display("\n--- TEST 5: Branch TAKEN ---");
        pcImm_NEXTPC_rs1Imm = 2'b01; // Instruction is a branch...
        condition_branch     = 1'b1;  // ...AND the ALU said the if-statement was True!
        pcImm               = 32'd800;  // We expect the output to be 800
        rs1Imm              = 32'd2000; 
        pc4   = 32'd120;  
        #10;

        // End the simulation
        $display("\nAll Unit Tests Finished!");
        $finish;
    end    
endmodule
