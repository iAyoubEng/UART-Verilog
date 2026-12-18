//////////////////////////////////////////////////////////////////////
// File Downloaded from http://www.nandland.com
//////////////////////////////////////////////////////////////////////

// This testbench will exercise the UART RX.
// It sends out byte 0x37, and ensures the RX receives it correctly.
`timescale 1ns/10ps

module rx_sim();

  // Testbench uses a 25 MHz clock (same as Go Board)
  // Want to interface to 115200 baud UART
  // 25000000 / 115200 = 217 Clocks Per Bit.
  parameter c_CLOCK_PERIOD_NS = 10;
  parameter c_CLKS_PER_BIT    = 868;
  parameter c_BIT_PERIOD      = 8680;
  
  reg r_Clock = 0;
  reg r_RX_Serial = 1;
  wire [7:0] w_RX_Byte;
  

  // Takes in input byte and serializes it 
  task UART_WRITE_BYTE;
    input [7:0] i_Data;
    integer ii;
    begin
        // Start bit
        r_RX_Serial = 1'b0;
        #(c_BIT_PERIOD);

        // Data bits, LSB first
        for (ii = 0; ii < 8; ii = ii + 1) begin
            r_RX_Serial = i_Data[ii];
            #(c_BIT_PERIOD);
        end

        // Stop bit
        r_RX_Serial = 1'b1;
        #(c_BIT_PERIOD);
    end
endtask
  
  reciver #(.clks_per_bit(c_CLKS_PER_BIT)) uut
  (.i_clk(r_Clock),
     .i_reciver_bit(r_RX_Serial),
     .o_rx_dv(),
     .o_recived_byte(w_RX_Byte)
     );
  
  always
    #(c_CLOCK_PERIOD_NS/2) r_Clock <= !r_Clock;

  
  // Main Testing:
  initial
    begin
      // Send a command to the UART (exercise Rx)
      @(posedge r_Clock);
      UART_WRITE_BYTE(8'h37);
      @(posedge r_Clock);
            
      // Check that the correct command was received
      if (w_RX_Byte == 8'h37)
        $display("Test Passed - Correct Byte Received");
      else
        $display("Test Failed - Incorrect Byte Received");
    $finish();
    end
  

  
endmodule
