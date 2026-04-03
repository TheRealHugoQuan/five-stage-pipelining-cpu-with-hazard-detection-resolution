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
`timescale 1ns / 1ps

module alu_tb();

   reg[4: 0] aluc;
   reg [31: 0] a, b;

   wire [31: 0] out; 
   wire condition_branch;
    
   alu alu_tb(
        .aluc(aluc),
        .a(a),
        .b(b),
        .condition_branch(condition_branch),
        .out(out)
    ); 
       // 3. THE SELF-CHECKING TEST SCRIPT
    initial begin
        $display("Starting Automated ALU Verification...");

        // ---------------------------------------------------------------------
        // TEST 1: Standard Addition
        // ---------------------------------------------------------------------
        a = 32'd15;
        b = 32'd25;
        aluc = 5'b00000; 
        #10;
        if (out !== 32'd40) begin
            $display("FATAL ERROR (Test 1): ADD Failed! Expected 40, Got %0d", out);
            $stop;
        end

        // ---------------------------------------------------------------------
        // TEST 2: Subtraction (Testing negatives)
        // ---------------------------------------------------------------------
        a = 32'd10;
        b = 32'd30;
        aluc = 5'b00001; // 10 - 30 = -20
        #10;
        // -20 in 32-bit Two's Complement is FFFFFFEC
        if (out !== 32'hFFFFFFEC) begin
            $display("FATAL ERROR (Test 2): SUB Failed! Expected -20 (FFFFFFEC), Got %h", out);
            $stop;
        end

        // ---------------------------------------------------------------------
        // TEST 3: Arithmetic Shift Right (SRA)
        // ---------------------------------------------------------------------
        a = 32'hF0000000; // A very negative number (Top 4 bits are 1111)
        b = 32'd4;        // Shift right by 4
        aluc = 5'b01001; 
        #10;
        // Because it is an Arithmetic shift, it must pull 1s in from the left!
        // The result should be FF000000. If it pulled 0s, it would be 0F000000.
        if (out !== 32'hFF000000) begin
            $display("FATAL ERROR (Test 3): SRA Failed! Sign bit was not preserved. Got %h", out);
            $stop;
        end

        // ---------------------------------------------------------------------
        // TEST 4: The JALR Bit-Clear Trick
        // ---------------------------------------------------------------------
        a = 32'd10;
        b = 32'd11;       // 10 + 11 = 21 (Binary: ...10101)
        aluc = 5'b01010;  // JALR Code
        #10;
        // The ALU should calculate 21, but forcefully clear the LSB. 
        // 21 (10101) becomes 20 (10100).
        if (out !== 32'd20) begin
            $display("FATAL ERROR (Test 4): JALR Trick Failed! Expected LSB to clear to 20, Got %0d", out);
            $stop;
        end

        // ---------------------------------------------------------------------
        // TEST 5: Signed Branch Less Than (BLT)
        // ---------------------------------------------------------------------
        a = 32'hFFFFFFFF; // -1
        b = 32'd5;        // 5
        aluc = 5'b01101;  // BLT code
        #10;
        // -1 is less than 5, so condition_branch must be 1.
        if (condition_branch !== 1'b1) begin
            $display("FATAL ERROR (Test 5): BLT Failed! Signed comparison broken.");
            $stop;
        end

        // ---------------------------------------------------------------------
        // TEST 6: Unsigned Branch Less Than (BLTU)
        // ---------------------------------------------------------------------
        a = 32'hFFFFFFFF; // Represents 4,294,967,295 in Unsigned
        b = 32'd5;        // 5
        aluc = 5'b01111;  // BLTU code
        #10;
        // 4.2 Billion is NOT less than 5. condition_branch must be 0!
        if (condition_branch !== 1'b0) begin
            $display("FATAL ERROR (Test 6): BLTU Failed! Unsigned comparison broken.");
            $stop;
        end

        $display("\n=======================================");
        $display("   ALL ALU TESTS PASSED SUCCESSFULLY!  ");
        $display("=======================================\n");
        $finish;
        
    end
        
endmodule