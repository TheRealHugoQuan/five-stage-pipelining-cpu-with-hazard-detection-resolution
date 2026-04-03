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


module foward_unit_tb();

   // --- SIGNALS FROM OLDER INSTRUCTIONS (The "Future" Data) ---
    reg me_writeReg;      // Is the instruction in the Memory stage planning to write?
    reg wb_writeReg;      // Is the instruction in the Writeback stage planning to write?
    reg [4: 0] me_rd;     // The destination register of the ME stage instruction
    reg [4: 0] wb_rd;     // The destination register of the WB stage instruction
    
    // --- SIGNALS FROM CURRENT INSTRUCTION (The "Present" Needs) ---
    reg [4: 0] ex_rs1;    // The Source 1 register the ALU currently needs
    reg [4: 0] ex_rs2;    // The Source 2 register the ALU currently needs
    reg [4: 0] me_rs2;    // The Source 2 register the RAM currently needs (For Store instructions)

    // --- OUTPUT MUX CONTROLS (The Track Switches) ---
    wire [1: 0] ex_forwardA; // Controls ALU Input A MUX
    wire [1: 0] ex_forwardB; // Controls ALU Input B MUX
    wire me_forwardC;        // Controls Data Memory Write MUX
    
    forward_unit forward_unit_tb(
        .me_writeReg(me_writeReg),
        .wb_writeReg(wb_writeReg),
        .me_rd(me_rd),
        .wb_rd(wb_rd),
        .ex_rs1(ex_rs1),
        .ex_rs2(ex_rs2),
        .ex_forwardA(ex_forwardA),
        .ex_forwardB(ex_forwardB),
        .me_forwardC(me_forwardC)
    );
    
    initial begin 
        $monitor("Time: %0t | ex_rs1:%0d ex_rs2:%0d me_rs2:%0d || ME_rd:%0d WB_rd:%0d || FwdA:%b FwdB:%b FwdC:%b", 
                 $time, ex_rs1, ex_rs2, me_rs2, me_rd, wb_rd, ex_forwardA, ex_forwardB, me_forwardC);
                 
        // ---------------------------------------------------------------------
        // TEST 1: No Hazards (Everything is safe)
        // ---------------------------------------------------------------------
        ex_rs1      = 5'd1;
        ex_rs2      = 5'd2;
        me_rs2      = 5'd3; 
        me_writeReg = 1'b1;  
        me_rd       = 5'd8;  // ME writing to x8 (No match)
        wb_writeReg = 1'b1;  
        wb_rd       = 5'd9;  // WB writing to x9 (No match)
        #10;
        
        $display("\n--- TEST 2: EX Hazard on rs1 (Expect A:01, B:00, C:0) ---");
        ex_rs1      = 5'd5;  // ALU wants x5!
        ex_rs2      = 5'd2;
        me_rs2      = 5'd3;  
        me_writeReg = 1'b1;  
        me_rd       = 5'd5;  // ME is calculating x5! (MATCH)
        wb_writeReg = 1'b0;  
        wb_rd       = 5'd0;  
        #10;
        
        // ---------------------------------------------------------------------
        // TEST 3: MEM Hazard on rs2 (Data needed for ALU B, 2 steps ahead)
        // ---------------------------------------------------------------------
        $display("\n--- TEST 3: MEM Hazard on rs2 (Expect A:00, B:10, C:0) ---");
        ex_rs1      = 5'd1;  
        ex_rs2      = 5'd7;  // ALU wants x7!
        me_rs2      = 5'd3;
        me_writeReg = 1'b0;  
        me_rd       = 5'd0;  
        wb_writeReg = 1'b1;  
        wb_rd       = 5'd7;  // WB is finalizing x7! (MATCH)        
        #10;
        
        // ---------------------------------------------------------------------
        // TEST 4: The Double Hazard (ME and WB both have the data)
        // ---------------------------------------------------------------------
        $display("\n--- TEST 4: Double Hazard on rs1 (Expect A:01, B:00, C:0 - ME MUST WIN) ---");
        ex_rs1      = 5'd4;  // ALU wants x4!
        ex_rs2      = 5'd2;  
        me_rs2      = 5'd3;
        me_writeReg = 1'b1;  
        me_rd       = 5'd4;  // ME has x4 (Most Recent)
        wb_writeReg = 1'b1;  
        wb_rd       = 5'd4;  // WB also has x4 (Older)
        #10;
        
        // ---------------------------------------------------------------------
        // TEST 5: The Store-Forwarding Hazard (Writeback to Memory Stage)
        // ---------------------------------------------------------------------
        // Scenario: 
        // 1. ADD x6, x1, x2 (Currently in WB stage, about to save x6)
        // 2. SW  x6, 0(x8)  (Currently in ME stage, needs x6 to write to RAM)
        $display("\n--- TEST 5: Store Hazard (Expect A:00, B:00, C:1) ---");
        ex_rs1      = 5'd1;  
        ex_rs2      = 5'd2;  
        me_rs2      = 5'd6;  // The RAM chip needs x6 to store it!
        me_writeReg = 1'b0;  // (Store instructions don't write to registers)
        me_rd       = 5'd0;  
        wb_writeReg = 1'b1;  
        wb_rd       = 5'd6;  // WB is holding the fresh x6! (MATCH for C)
        #10;

        $display("\nAll Forwarding Tests Finished!");
        $finish;
    end
        
endmodule
