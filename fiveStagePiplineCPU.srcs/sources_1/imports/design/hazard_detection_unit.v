module hazard_detection_unit(
    // --- SIGNALS FROM THE EX STAGE (Looking 1 instruction ahead) ---
    // Is the instruction currently in the Execute stage trying to read from RAM?
    // (In your controller, 000 means off. Anything else like 001 or 010 means a Load)
    input [2: 0] ex_readMem, 
    // Which register is that EX stage instruction planning to save the RAM data into?
    input [4: 0] ex_rd,      

    // --- SIGNALS FROM THE ID STAGE (The current instruction) ---
    // Which registers does the instruction currently decoding need to do its math?
    input [4: 0] id_rs1,     
    input [4: 0] id_rs2,

    // --- OUTPUT CONTROL ---
    // 1 = STALL the pipeline. 0 = Run normally.
    output reg pause         
);

always @(*) begin
    // Default to running smoothly without stalling
    pause = 1'b0; 

    // =========================================================================
    // THE LOAD-USE HAZARD DETECTOR
    // =========================================================================
    // Condition 1: Is the instruction right in front of us a Memory Load? (ex_readMem != 0)
    // Condition 2: Does our current instruction need to read the register (id_rs1 or id_rs2) 
    //              that the Load instruction is going to write to (ex_rd)?
    if((ex_readMem != 3'b000) && (ex_rd != 5'd0) && ((ex_rd == id_rs1) || (ex_rd == id_rs2))) begin begin
        
        // Time travel is impossible! We cannot forward data from RAM before the 
        // RAM has actually fetched it. We must freeze the pipeline for 1 cycle.
        pause = 1'b1; 
        
    end
end

endmodule