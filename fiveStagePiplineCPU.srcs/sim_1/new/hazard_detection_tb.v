`timescale 1ns / 1ps

module hazard_detection_tb();

    // =========================================================================
    // 1. MOTHERBOARD WIRES
    // =========================================================================
    reg [2:0] ex_readMem;
    reg [4:0] ex_rd;
    reg [4:0] id_rs1;
    reg [4:0] id_rs2;

    wire pause;

    // =========================================================================
    // 2. DEVICE UNDER TEST (DUT)
    // =========================================================================
    hazard_detection_unit hazard_detection_tb (
        .ex_readMem(ex_readMem),
        .ex_rd(ex_rd),
        .id_rs1(id_rs1),
        .id_rs2(id_rs2),
        .pause(pause) // No comma!
    );

    // =========================================================================
    // 3. THE SELF-CHECKING TEST SCRIPT
    // =========================================================================
    initial begin
        $display("Starting Hazard Detection (Brakes) Verification...");

        // ---------------------------------------------------------------------
        // TEST 1: Normal Math Instruction (No Load)
        // ---------------------------------------------------------------------
        // The EX instruction is an ADD, not a LW. Even though the registers match,
        // the Forwarding Unit will handle it. We should NOT pause.
        ex_readMem = 3'b000; // 000 = Not reading from RAM
        ex_rd      = 5'd5;
        id_rs1     = 5'd5;
        id_rs2     = 5'd2;
        #10;
        
        if (pause !== 1'b0) begin
            $display("FATAL ERROR (Test 1): Braked on a normal math instruction!");
            $stop;
        end

        // ---------------------------------------------------------------------
        // TEST 2: Load Instruction, but NO dependency
        // ---------------------------------------------------------------------
        // EX instruction is a LW loading into x8. ID instruction needs x5 and x2.
        // No collision. Keep running.
        ex_readMem = 3'b001; // 001 = Load Word
        ex_rd      = 5'd8;
        id_rs1     = 5'd5;
        id_rs2     = 5'd2;
        #10;
        
        if (pause !== 1'b0) begin
            $display("FATAL ERROR (Test 2): Braked when there was no hazard!");
            $stop;
        end

        // ---------------------------------------------------------------------
        // TEST 3: THE FATAL LOAD-USE HAZARD (rs1 Collision)
        // ---------------------------------------------------------------------
        // EX instruction is a LW loading into x5. ID instruction NEEDS x5 right now.
        // We MUST pause the CPU to wait for the RAM!
        ex_readMem = 3'b001;
        ex_rd      = 5'd5;   // Writing to x5
        id_rs1     = 5'd5;   // Reading from x5 (HAZARD!)
        id_rs2     = 5'd2;
        #10;
        
        if (pause !== 1'b1) begin
            $display("FATAL ERROR (Test 3): Failed to brake for an rs1 Load-Use Hazard!");
            $stop;
        end

        // ---------------------------------------------------------------------
        // TEST 4: THE FATAL LOAD-USE HAZARD (rs2 Collision)
        // ---------------------------------------------------------------------
        // Same as above, but the collision happens on the second input wire.
        ex_readMem = 3'b010; // Another type of load (e.g., Load Halfword)
        ex_rd      = 5'd9;   
        id_rs1     = 5'd1;   
        id_rs2     = 5'd9;   // Reading from x9 (HAZARD!)
        #10;
        
        if (pause !== 1'b1) begin
            $display("FATAL ERROR (Test 4): Failed to brake for an rs2 Load-Use Hazard!");
            $stop;
        end

        // ---------------------------------------------------------------------
        // TEST 5: The x0 Trap (Hardware Ground)
        // ---------------------------------------------------------------------
        // EX is loading into x0. ID is trying to read x0. 
        // Because x0 is permanently hardwired to 0, we don't care what the RAM 
        // says. We can safely read x0 right now. Do NOT pause!
        ex_readMem = 3'b001; 
        ex_rd      = 5'd0;   
        id_rs1     = 5'd0;   
        id_rs2     = 5'd2;   
        #10;
        
        if (pause !== 1'b0) begin
            $display("FATAL ERROR (Test 5): You braked for x0! The CPU is wasting a clock cycle.");
            $stop;
        end

        // =====================================================================
        // SUCCESS
        // =====================================================================
        $display("\n=======================================");
        $display("   ALL HAZARD TESTS PASSED PERFECTLY!  ");
        $display("=======================================\n");
        $finish;
    end

endmodule