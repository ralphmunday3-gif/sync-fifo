module tb;
  localparam WIDTH = 16;
  localparam DEPTH = 8;
  logic clk = 0, reset = 1, wr_en = 0, rd_en = 0;
  logic [WIDTH-1:0] wr_data = 0, rd_data;
  logic full, empty;
  
  

  my_fifo #(.WIDTH(WIDTH), .DEPTH(DEPTH)) dut (.clk(clk), .reset(reset), .wr_en(wr_en), .wr_data(wr_data),
               .rd_en(rd_en), .rd_data(rd_data), .full(full), .empty(empty));
  always #5 clk = ~clk;
  
  //creates variables to store checks and errors
  int checks = 0;
  int errors = 0;
  
  //check on every clock edge that the FIFO is never full and empty at once
  always @(posedge clk)
    if (!reset)
      assert (!(full && empty))
      else begin
        errors++;
        $display("FAIL: full and empty at the same time");
      end
  
  //check that the write pointer doesn't move when the FIFO is full
  logic fifo_full = 0;
  logic [$clog2(DEPTH):0] old_wr_ptr = 0;
  always @(posedge clk) begin
    if (!reset && fifo_full)
      assert (old_wr_ptr == dut.wr_ptr)
      else begin
        errors++;
        $display("FAIL: write pointer moved when full");
      end
    //remember these for the next clock edge
    fifo_full <= full;
    old_wr_ptr <= dut.wr_ptr;
  end
  
  //creates a queue that is a simple model of what the FIFO should contain
  logic [WIDTH-1:0] model [$];
  
  //creates a task that stores data into the FIFO
  task store(logic [WIDTH-1:0]data);
    wr_en = 1;
    wr_data = data;
    
    //test if the model is full using its length instead of full variable in case it's broken
    if (model.size() < DEPTH)
      model.push_back(data);
    #10 wr_en = 0;
  endtask
 
  //creates a task that takes data from the FIFO and compares it to what is expected
  task take();
    logic [WIDTH-1:0] expected;
    rd_en = 1;
    if (model.size() > 0) begin
      expected = model.pop_front();
      checks ++;
      if (rd_data !== expected) begin
      	$display("FAIL: output is %0d, expected is %0d", rd_data, expected);
      	errors ++;
      end
    end
    #10 rd_en = 0;
  endtask
  
  //creates a task that checks if the FIFO is full and empty
  task check_flags();
    checks ++;
    if (full !== 1 && model.size() === DEPTH) begin
      errors ++;
      $display("The FIFO wasn't full, but the model said it was");
    end
    else if (full !== 0 && model.size() < DEPTH) begin
      errors ++;
      $display("The FIFO was full, but the model said it wasn't");
    end
    checks ++;
    if (empty !== 1 && model.size() === 0) begin
      errors ++;
      $display("The FIFO wasn't empty, but the model said it was");
    end
    else if (empty !== 0 && model.size() > 0) begin
      errors ++;
      $display("The FIFO was empty, but the model said it wasn't");
    end
  endtask
  
  //creates a task that compares results when reading and writing on the same clock edge
  task store_take(logic [WIDTH-1:0] data);
    logic [WIDTH-1:0] expected;
    int size_before;
    wr_en = 1;
    rd_en = 1;
    wr_data = data;
    size_before = model.size();
    if (size_before > 0) begin
      expected = model.pop_front();
      checks ++;
      if (rd_data !== expected) begin
          $display("FAIL: output is %0d, expected is %0d", rd_data, expected);
          errors ++;
      end
    end
    if (size_before < DEPTH) begin
      model.push_back(data);
    end
    #10 wr_en =0;
      rd_en = 0;
  endtask
      
  initial begin
    $dumpfile("dump.vcd");
    $dumpvars;
    
    
    //reset after 12 so we don't try to read or write on a clock edge
    #12 reset = 0;
    
    //store A, B, C, D, ..., etc. until the FIFO is full
    for (int i = 0; i < DEPTH; i++)
      store("A" + i);
    
    //test whether the FIFO is actually full
    checks ++;
    if (full === 1)
      $display("PASS: FIFO is full");
	else begin
      $display("FAIL: full is %b, expected 1", full);
      errors ++;
    end
    
    //attempt to store when FIFO is full
    store("E");
    
    //check FIFO is still full
    checks ++;
    if (full === 1)
      $display("PASS: FIFO is still full");
    else begin
      $display("FAIL: FIFO isn't full");
      errors ++;
    end
    
    //test if E has been stored
    checks ++;
    if (rd_data === "A")
      $display("PASS: FIFO was full and didn't store E");
	else begin
      $display("FAIL: FIFO stored when it was full, oldest item stored was %c, expected A",rd_data);
      errors ++;
    end
    
    //empty the FIFO
    repeat (DEPTH) begin
      take();
    end
    
    //attempt to take when the FIFO is empty
    rd_en = 1;
    #10 rd_en = 0;
	
    //check the FIFO is empty
    checks ++;
    if (empty === 1)
      $display("PASS: FIFO is empty");
    else begin
      $display("FAIL: FIFO isn't empty");
      errors ++;
    end
    
    //store smallest and largest WIDTH-bit values to see if they fit
    store(0);
    store('1);//every bit set to 1
    take();
    take();
    //do 1000 random stores, takes, or stores and takes to test the outputs
    repeat (1000) begin
   		case($urandom_range(2, 0))
          0: store($urandom_range(2**WIDTH-1, 0));
          1: take();
          2: store_take($urandom_range(2**WIDTH-1, 0));
        endcase
      check_flags();
    end
    
    //take from the FIFO until the model is empty, and check if the FIFO is empty
    while (model.size() > 0)
      take();
    check_flags();
    
    
    //display the number of checks and errors in the log
    $display("WIDTH = %0d, DEPTH = %0d", WIDTH, DEPTH);
    $display("The number of checks was %0d", checks);
    $display("The number of errors was %0d", errors);
    if (errors)
      $display("TESTS FAILED");
    else
      $display("ALL TESTS PASSED");
    
    #10 $finish;
  end
endmodule

