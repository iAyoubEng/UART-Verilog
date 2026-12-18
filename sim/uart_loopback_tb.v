`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// UART testbench: Tx_ -> serial line -> reciver
// Sim time: ~87 us per byte. In Vivado run "run all" (or set runtime to -all).
//////////////////////////////////////////////////////////////////////////////////
module uart_sim();

parameter c_clk_period_ns = 10; // 100 MHz
parameter c_clk_per_bit   = 868; // 100 MHz / 115200 baud

reg        r_clk     = 0;
reg        r_tx_dv   = 0;
reg  [7:0] r_tx_byte = 0;

wire       w_tx_active, w_tx_done, w_tx_bit;
wire       w_uart_line;
wire       w_rx_dv;
wire [7:0] w_rx_byte;

Tx_ #(.clk_per_bit(c_clk_per_bit)) tx (
    .i_clk      (r_clk),
    .i_tx_byte  (r_tx_byte),
    .i_tx_dv    (r_tx_dv),
    .o_tx_bit   (w_tx_bit),
    .o_tx_active(w_tx_active),
    .o_tx_done  (w_tx_done)
);

// Tx already drives 1 when idle, so the line can connect straight through
assign w_uart_line = w_tx_bit;

reciver #(.clks_per_bit(c_clk_per_bit)) rx (
    .i_clk         (r_clk),
    .i_reciver_bit (w_uart_line),
    .o_rx_dv       (w_rx_dv),
    .o_recived_byte(w_rx_byte)
);


always #(c_clk_period_ns/2) r_clk = ~r_clk;

// Send one byte through Tx and check what Rx receives
task send;
    input [7:0] data;
    begin
        @(posedge r_clk);
        r_tx_byte <= data;
        r_tx_dv   <= 1'b1;
        @(posedge r_clk);
        r_tx_dv   <= 1'b0;

        @(posedge w_rx_dv);              // receiver says "byte ready"
       
        if (w_rx_byte === data)
            $display("t=%t  PASS  sent 0x%h  received 0x%h", $time, data, w_rx_byte);
        else begin
           
            $display("t=%t  FAIL  sent 0x%h  received 0x%h", $time, data, w_rx_byte);
        end

        @(posedge w_tx_done);            // wait for Tx to finish its stop bit
        @(posedge r_clk);
    end
endtask

initial begin

    send(8'h3F);
    send(8'h00);         // all zeros
    send(8'hFF);           // all ones
    send(8'hA5);           // 1010_0101
    send(8'h5A);           // 0101_1010
    send(8'h01);         // only LSB  
    send(8'h80);          // only MSB
    send(8'h37);


    #1000000 $finish;
end



endmodule