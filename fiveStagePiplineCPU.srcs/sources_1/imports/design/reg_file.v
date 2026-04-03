module reg_file(
    input rst, 
    input clk,
     
    input write_reg,                // Write Enable signal (from the WB stage)
    input [4: 0] rs1,               // Address of Source Register 1 (from the ID stage)
    input [4: 0] rs2,               // Address of Source Register 2 (from the ID stage)
    input [4: 0] target_reg,        // Address of Destination Register (rd) (from the WB stage)
    input [31: 0] write_rd_data,    // The actual data to save (from the WB stage)

    output reg [31: 0] read_rs1_data, // The data sent to the EX stage
    output reg [31: 0] read_rs2_data  // The data sent to the EX stage
);

// The physical memory array: 32 registers, each 32-bits wide
reg [31: 0] regs[31: 0];

// =========================================================================
// SYNCHRONOUS WRITE BLOCK (Updates only on the clock tick)
// =========================================================================
always @(posedge clk) begin
    // 1. Is the WB stage telling us to write? (write_reg == 1)
    // 2. Hardware Protection: Never overwrite Register 0! (target_reg != 0)
    if(write_reg && target_reg != 5'h0) begin
        regs[target_reg] <= write_rd_data; // Use '<=' for sequential logic!
    end
end

// =========================================================================
// INITIALIZATION BLOCK (Runs once at power-on)
// =========================================================================
initial begin
    // Wipe all registers clean to prevent undefined 'X' states in simulation
    for (integer i = 0; i < 32; i = i + 1) begin
        regs[i] = 32'd0;
    end
    
    // Set Register x2 (The Stack Pointer / SP) to memory address 128.
    // This gives your C programs a physical place in RAM to store local 
    // variables and function return addresses when they start running.
    regs[5'd2] = 32'd128; 
end

// =========================================================================
// ASYNCHRONOUS READ BLOCK 1 (For rs1)
// =========================================================================
always @(*) begin
    // Rule 1: Register x0 is permanently hardwired to Ground (0)
    if(rs1 == 5'h0) begin
        read_rs1_data = 32'h0000_0000;
    end 
    else begin
        // Rule 2: INTERNAL FORWARDING (Same-Cycle Read-After-Write)
        // If the ID stage wants to read the EXACT SAME register that the WB 
        // stage is currently writing to, don't read the physical register (it holds old data). 
        // Instead, grab the incoming write wire directly!
        if(rs1 == target_reg && write_reg) begin // Note: Best practice to also check write_reg here!
            read_rs1_data = write_rd_data;
        end 
        // Rule 3: Normal Read
        else begin
            read_rs1_data = regs[rs1];
        end
    end
end

// =========================================================================
// ASYNCHRONOUS READ BLOCK 2 (For rs2)
// =========================================================================
always @(*) begin
    // Rule 1: Register x0 is permanently 0
    if(rs2 == 5'h0) begin
        read_rs2_data = 32'h0000_0000;
    end 
    else begin
        // Rule 2: INTERNAL FORWARDING
        if(rs2 == target_reg && write_reg) begin
            read_rs2_data = write_rd_data;
        end 
        // Rule 3: Normal Read
        else begin
            read_rs2_data = regs[rs2];
        end
    end
end

endmodule