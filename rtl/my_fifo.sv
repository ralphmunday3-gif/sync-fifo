module my_fifo #(
  //WIDTH is the number of bits each piece of data has
  parameter WIDTH = 8,
  //DEPTH is the number of slots the FIFO has and it has to be a power of 2 because of the way the  
  //pointers rely on the lap bit to work
  parameter DEPTH = 4   
)(
  input logic clk,
  input logic reset, //chose to use a synchronous active high
  input logic wr_en,
  input logic [WIDTH-1:0] wr_data,
  input logic rd_en,
  output logic [WIDTH-1:0] rd_data,
  output logic full,
  output logic empty
);
  //number of bits needed for the slot number
  localparam ADDR = $clog2(DEPTH);
  
  //create read and write pointers, the most significant bit is the lap and the other bits are the
  //slot
  logic [ADDR:0] wr_ptr, rd_ptr;
 
  //if the fifo isn't full and write is enabled, add to the write pointer
  always_ff @(posedge clk)
    if (reset)
    	wr_ptr <= 0;
    else if (!full && wr_en)
    	wr_ptr <= wr_ptr + 1;
 
  //if the fifo isn't empty and read is enabled, add to the read pointer
  always_ff @(posedge clk)
    if (reset)
    	rd_ptr <= 0;
    else if (!empty && rd_en)
    	rd_ptr <= rd_ptr + 1;

  //empty if the lap bits[ADDR] and the slot numbers[ADDR-1:0] are equal 
  assign empty = ((wr_ptr[ADDR] == rd_ptr[ADDR])&&(wr_ptr[ADDR-1:0] == rd_ptr[ADDR-1:0]));
  
  //full if the lap bits[ADDR] are different and the slot numbers[ADDR-1:0] are the same 
  assign full = ((wr_ptr[ADDR] != rd_ptr[ADDR])&&(wr_ptr[ADDR-1:0] == rd_ptr[ADDR-1:0]));

  //create the memory that's going to be stored in the fifo, it's going to be DEPTH slots
  logic [WIDTH-1:0] mem [0:DEPTH-1];
  
  //if the fifo isn't full and write is enabled, add memory to the fifo into the slot determined by the
  //write pointer
  always_ff @(posedge clk)
    if (!full && wr_en)
      mem[wr_ptr[ADDR-1:0]] <= wr_data;
  //create the output of the fifo
  assign rd_data = mem[rd_ptr[ADDR-1:0]];
  

endmodule  
  
  
  