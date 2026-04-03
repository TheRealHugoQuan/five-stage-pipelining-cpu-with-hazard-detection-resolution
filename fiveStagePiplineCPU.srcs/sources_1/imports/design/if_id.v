module if_id(
    input clk, 
    input rst, 
    input pause, // The "Freeze" signal from Hazard Detection
    input flush, // The "Squash" signal from NEXT_PC
    
    input [31: 0] if_pc,    // Incoming PC from IF stage
    input [31: 0] if_instr, // Incoming raw instruction from IF stage

    output reg [31: 0] id_pc,   // Outgoing PC held for ID stage
    output reg [31: 0] id_instr // Outgoing instruction held for ID stage
);

// Trigger ONLY on the rising edge of the clock (Synchronous Register)
always @(posedge clk) begin

    // =================================================================
    // STATE 1: RESET / FLUSH (The Bubble Generator)
    // =================================================================
    if(rst || flush) begin //when flush is happening
        id_pc    <= 32'd0;
        // This massive binary string is exactly: "addi x0, x0, 0" defualt code for no operation
        id_instr <= {12'h0, 5'b0, 3'b000, 5'b0, 7'b0010011}; //instruction for I command for decoding section gets the no operation when branch is happening
    end 
    
    // =================================================================
    // STATE 2: PAUSE (The Freeze)
    // =================================================================
    else if(pause) begin //for load hazard
        // Do absolutely nothing. 
        // By not assigning a new value to id_pc or id_instr, the D-Flip-Flops 
        // physically maintain their previous voltage states. 
        // The pipeline is stalled.
    end 
    
    // =================================================================
    // STATE 3: NORMAL FLOW (The Conveyor Belt)
    // =================================================================
    else begin
        // Lock in the new data from the IF stage and pass it to the ID stage
        id_pc    <= if_pc;
        id_instr <= if_instr;
    end
end

endmodule