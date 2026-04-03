module id_ex(

    input clk, 
    input rst, 
    input pause, // From Hazard Detection Unit (Load-Use stall)
    input flush, // From NEXT_PC (Branch taken)

    // inputs for EX
    input [4: 0] id_aluc, //alu control signal 5 bits
    input [1: 0] id_rs2Data_EX_imm32_4, //rs2 data or immediate data conmntrol signal
    input id_rs1Data_EX_PC, //rs1 or pc
    input id_aluOut_WB_memOut, //picking alu output or memory output control signal 
    input [1: 0] id_pcImm_NEXTPC_rs1Imm, //pc immediate or rs1 immediate control signal
    
    
    //these are control signals for the mem and 
    input id_writeReg,
    input [1: 0] id_writeMem,
    input [2: 0] id_readMem,
    
    input [31: 0] id_pc, //pc data
    input [31: 0] id_rs1Data, id_rs2Data, //rs2 rs1 data
    input [31: 0] id_imm32, //immediate data 
    input [4: 0] id_rd, //destination register
    
    //these are direcly fetched from the IF/ID stage after spilitting the 32 bit instruction because in forwarding unit, we need it to compare 
    //destination register with execution registers
    input [4: 0] id_rs1, //address of rs1
    input [4: 0] id_rs2, //address of rs2

    // --- OUTPUTS: Registered Signals heading into EX Stage ---
    output reg [4: 0] ex_aluc,
    output reg ex_aluOut_WB_memOut,
    output reg ex_rs1Data_EX_PC,
    output reg [1: 0] ex_rs2Data_EX_imm32_4,
    output reg ex_writeReg,
    output reg [1: 0] ex_writeMem,
    output reg [2: 0] ex_readMem,
    output reg [1: 0] ex_pcImm_NEXTPC_rs1Imm,
    
    output reg [31: 0] ex_pc,
    output reg [31: 0] ex_rs1Data, ex_rs2Data,
    output reg [31: 0] ex_imm32,
    output reg [4: 0] ex_rd,
    output reg [4: 0] ex_rs1,
    output reg [4: 0] ex_rs2
);

always @(posedge clk) begin
    // =========================================================================
    // STATE 1: FLUSH OR PAUSE (Injecting a clean Bubble)
    // =========================================================================
    if(rst || pause || flush) begin
        // Use non-blocking '<=' for all synchronous logic!
        ex_aluc                <= 5'b00000;
        ex_aluOut_WB_memOut    <= 1'b0;
        ex_rs1Data_EX_PC       <= 1'b0;
        ex_rs2Data_EX_imm32_4  <= 2'b01;
        
        // CRITICAL FIX: Turn OFF all write enables to sterilize the bubble!
        ex_writeReg            <= 1'b0; 
        ex_writeMem            <= 2'b00; 
        ex_readMem             <= 3'b000;
        
        ex_pcImm_NEXTPC_rs1Imm <= 2'b00;
        ex_pc                  <= 32'h0;
        ex_rs1Data             <= 32'd0;
        ex_rs2Data             <= 32'd0;
        ex_imm32               <= 32'd0;
        ex_rd                  <= 5'd0;
        ex_rs1                 <= 5'd0;
        ex_rs2                 <= 5'd0;
    end 
    // =========================================================================
    // STATE 2: NORMAL FLOW (Passing the baton)
    // =========================================================================
    else begin
        ex_aluc                <= id_aluc;
        ex_aluOut_WB_memOut    <= id_aluOut_WB_memOut;
        ex_rs1Data_EX_PC       <= id_rs1Data_EX_PC;
        ex_rs2Data_EX_imm32_4  <= id_rs2Data_EX_imm32_4;
        ex_writeReg            <= id_writeReg;
        ex_writeMem            <= id_writeMem;
        ex_readMem             <= id_readMem;
        ex_pcImm_NEXTPC_rs1Imm <= id_pcImm_NEXTPC_rs1Imm;
        ex_pc                  <= id_pc;
        ex_rs1Data             <= id_rs1Data;
        ex_rs2Data             <= id_rs2Data;
        ex_imm32               <= id_imm32;
        ex_rd                  <= id_rd;
        ex_rs1                 <= id_rs1;
        ex_rs2                 <= id_rs2;
    end
end

endmodule