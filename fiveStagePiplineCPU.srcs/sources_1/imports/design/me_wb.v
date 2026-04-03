module me_wb(
    input clk, rst,
    
    input me_aluOut_WB_memOut, //control signal for aluout or memory out
    input me_writeReg, //write register control signal
    input [31: 0] me_outMem, //memory result
    input [31: 0] me_outAlu, //alu result
    input [4: 0] me_rd, //destination register from IF/ID stage

    output reg wb_aluOut_WB_memOut,
    output reg wb_writeReg,
    output reg [31: 0] wb_outMem,
    output reg [31: 0] wb_outAlu,
    output reg [4: 0] wb_rd
);

always @(posedge clk) begin
    if(rst) begin
        wb_aluOut_WB_memOut = 1'b0;
        wb_writeReg = 1'b1;
        wb_outMem = 32'd0;
        wb_outAlu = 32'd0;
        wb_rd = 5'd0;
    end else begin
        wb_aluOut_WB_memOut <= me_aluOut_WB_memOut;
        wb_writeReg <= me_writeReg;
        wb_outMem <= me_outMem;
        wb_outAlu <= me_outAlu;
        wb_rd <= me_rd;
    end
end

endmodule