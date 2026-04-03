module data_mem(
    input clk,                 // System clock. RAM writes only happen on the clock tick.
    input rst,                 // Reset signal (though not actively wiping the RAM in this specific code)
    input [1: 0] write_mem,    // Write control: 00=Off, 01=Word(32b), 10=Halfword(16b), 11=Byte(8b)
    input [2: 0] read_mem,     // Read control: bit[2]=Sign Extend, bits[1:0]=Size (Word/Half/Byte)

    input [31: 0] address,     // The physical memory address to access (calculated by the ALU)
    input [31: 0] write_data,  // The data we want to save into the RAM (from rs2)

    output reg [31: 0] out_mem // The data we pulled out of the RAM to send to the Writeback stage
);

// =========================================================================
// THE PHYSICAL MEMORY ARRAY (SRAM)
// =========================================================================
// This creates exactly 128 "buckets" of memory. 
// Each bucket is exactly 8 bits (1 Byte) wide. 
// Total capacity: 128 Bytes
reg [7: 0] data [127: 0];

// =========================================================================
// ASYNCHRONOUS READ BLOCK (Combinational Logic)
// RAM reads happen instantly the moment the address stabilizes.
// =========================================================================
always @(*) begin
    // Look at the bottom 2 bits of read_mem to determine HOW MUCH data to fetch
    case (read_mem[1: 0])
        
        // 00: Memory is turned OFF. Output safe zeros.
        2'b00:begin
            out_mem = 32'b0; 
        end
        
        // 01: LOAD WORD (lw) - Fetch 4 Bytes (32 bits)
        2'b01:begin
            // RISC-V uses LITTLE-ENDIAN format. 
            // The lowest memory address holds the lowest 8 bits of the number.
            // The { } operator splices these 4 separate buckets side-by-side into one 32-bit wire.
            out_mem = {data[address + 3], data[address + 2], data[address + 1], data[address]};
        end
        
        // 10: LOAD HALFWORD (lh, lhu) - Fetch 2 Bytes (16 bits)
        2'b10:begin
            // read_mem[2] is the "Sign Extend" flag.
            if(read_mem[2]) 
                // SIGN EXTENSION (lh): Look at the highest bit of the fetched data (data[address+1][7]).
                // Replicate that single bit 16 times to fill the top half of the 32-bit register.
                out_mem = {{16{data[address + 1][7]}}, data[address + 1], data[address]};
            else 
                // ZERO EXTENSION (lhu): Just fill the top 16 bits with hardcoded zeros.
                out_mem = {16'b0, data[address + 1], data[address]};
        end
        
        // 11: LOAD BYTE (lb, lbu) - Fetch 1 Byte (8 bits)
        2'b11:begin
            if(read_mem[2]) 
                // SIGN EXTENSION (lb): Replicate the sign bit 24 times to fill the empty space.
                out_mem = {{24{data[address][7]}}, data[address]};
            else 
                // ZERO EXTENSION (lbu): Fill the top 24 bits with zeros.
                out_mem = {24'b0, data[address]};
        end 
        
        // Default safety catch
        default:begin
            out_mem = 32'b0;
        end
    endcase
end

// =========================================================================
// SYNCHRONOUS WRITE BLOCK (Sequential Logic)
// RAM writes permanently change the state of the silicon, so they MUST 
// be synchronized to the clock edge.
// =========================================================================
always @(posedge clk) begin
    case (write_mem)
        
        // 01: STORE WORD (sw) - Save 4 Bytes
        2'b01:begin
            // CRITICAL FIX: Use non-blocking '<=' to prevent simulation race conditions!
            // Slice the 32-bit write_data into four 8-bit chunks and drop them into the buckets.
            data[address + 3] <= write_data[31: 24]; // Top 8 bits go to highest address
            data[address + 2] <= write_data[23: 16];
            data[address + 1] <= write_data[15: 8];
            data[address]     <= write_data[7: 0];   // Bottom 8 bits go to base address (Little-Endian)
        end
        
        // 10: STORE HALFWORD (sh) - Save 2 Bytes
        2'b10:begin
            // Ignore the top 16 bits of write_data. Only save the bottom 16 bits.
            data[address + 1] <= write_data[15: 8];
            data[address]     <= write_data[7: 0];
        end
       
        // 11: STORE BYTE (sb) - Save 1 Byte
        2'b11:begin
            // Ignore the top 24 bits of write_data. Only save the bottom 8 bits.
            data[address]     <= write_data[7: 0];
        end 
        
        // 00 or Default: Do nothing. The memory is safe.
        default: begin
            // Intentionally empty. If we aren't storing, don't change the memory.
        end
    endcase
end
endmodule