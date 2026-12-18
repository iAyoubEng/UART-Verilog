`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// UART transmitter: 8 data bits, 1 start bit (0), 1 stop bit (1), no parity.
// 100 MHz clock / 115200 baud = 868 clocks per bit.
//////////////////////////////////////////////////////////////////////////////////
module Tx_ #(parameter clk_per_bit = 868)
(
    input        i_clk,
    input  [7:0] i_tx_byte,
    input        i_tx_dv,
    output reg   o_tx_bit = 1'b1,     // line idles high
    output       o_tx_active,
    output       o_tx_done
);

// states
parameter idle      = 3'd0;
parameter start_bit = 3'd1;
parameter data_bits = 3'd2;
parameter stop_bit  = 3'd3;
parameter cleanup   = 3'd4;

reg [2:0] r_sm_main   = idle;
reg [9:0] r_clk_count = 0;
reg [2:0] r_bit_index = 0;
reg [7:0] r_tx_data   = 0;
reg       r_tx_active = 0;
reg       r_tx_done   = 0;

always @(posedge i_clk) begin
    case (r_sm_main)
    idle: begin
        o_tx_bit    <= 1'b1;    // idle line = 1
        r_tx_done   <= 1'b0;
        r_clk_count <= 0;
        r_bit_index <= 0;
        if (i_tx_dv == 1'b1) begin
            r_tx_active <= 1'b1;
            r_tx_data   <= i_tx_byte;
            r_sm_main   <= start_bit;
        end else
            r_sm_main <= idle;
    end

    start_bit: begin
        o_tx_bit <= 1'b0;
        if (r_clk_count < clk_per_bit - 1) begin
            r_clk_count <= r_clk_count + 1;
            r_sm_main   <= start_bit;
        end else begin
            r_clk_count <= 0;
            r_sm_main   <= data_bits;
        end
    end

    data_bits: begin
        o_tx_bit <= r_tx_data[r_bit_index];   // LSB first
        if (r_clk_count < clk_per_bit - 1) begin
            r_clk_count <= r_clk_count + 1;
            r_sm_main   <= data_bits;
        end else begin
            r_clk_count <= 0;
            if (r_bit_index < 7) begin
                r_bit_index <= r_bit_index + 1;
                r_sm_main   <= data_bits;
            end else begin
                r_bit_index <= 0;
                r_sm_main   <= stop_bit;
            end
        end
    end

    stop_bit: begin
        o_tx_bit <= 1'b1;
        if (r_clk_count < clk_per_bit - 1) begin   
            r_clk_count <= r_clk_count + 1;
            r_sm_main   <= stop_bit;
        end else begin
            r_tx_done   <= 1'b1;
            r_clk_count <= 0;
            r_tx_active <= 1'b0;
            r_sm_main   <= cleanup;
        end
    end

    cleanup: begin
        r_tx_done <= 1'b0;// done is one clock pulse
        r_sm_main <= idle;
    end

    default: r_sm_main <= idle;
    endcase
end

assign o_tx_active = r_tx_active;
assign o_tx_done   = r_tx_done;

endmodule