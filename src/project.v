/*
 * Copyright (c) 2026 Nicklaus Thompson
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module tt_um_bringup_timer (
    input  wire [7:0] ui_in,    // Dedicated inputs
    output wire [7:0] uo_out,   // Dedicated outputs
    input  wire [7:0] uio_in,   // IOs: Input path
    output wire [7:0] uio_out,  // IOs: Output path
    output wire [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
    input  wire       ena,      // always 1 when the design is powered, so you can ignore it
    input  wire       clk,      // clock
    input  wire       rst_n     // reset_n - low to reset
);

	// Parameters
	localparam NUM_CHANNELS = 8;
	localparam TIMER_WIDTH = 32;
	localparam CLOCK_WIDTH = 12;
	
	// Signals
	wire rst;
	assign rst = ~rst_n;
	
	// All output pins must be assigned. If not used, assign to 0.
	//assign uo_out  = ui_in + uio_in;  // Example: ou_out is the sum of ui_in and uio_in
	assign uio_out = 0;
	assign uio_oe  = 0;

	// List all unused inputs to prevent warnings
	wire _unused = &{ena, clk, rst_n, 1'b0};
	
	// SPI
	// WIP
	
	// Regfile
	// WIP
	
	// Timer starter
	// WIP
	
	// Main timer
	wire [TIMER_WIDTH - 1 : 0] timer_val;
	wire timer_final;
	
	loopable_timer loopable_timer_m (
		.clk_i(clk), .rst_i(rst), .en_i(1'b1), 
		.timer_loop_i(1'b1), .timer_start_i(1'b1), .max_val_i(32'h0000FFFF), 
		.timer_val_o(timer_val), .timer_final_o(timer_final)
	);
	
	// Timer output comparators
	wire [NUM_CHANNELS - 1:0] check_times [TIMER_WIDTH - 1:0];
	wire [NUM_CHANNELS - 1:0] time_detected;
	
	genvar i;
	generate
		for (i = 0; i < NUM_CHANNELS; i = i + 1) begin : time_checkers
			time_detector time_detector_m (
				.en_i(1'b1),
				.time_i(timer_val),
				.check_time_i(check_times[i]),
				.time_detected_o(time_detected[i])
			);
			
			assign check_times[i] = (i << 2);
		end
	endgenerate
	
	// Output channel managers
	genvar j;
	generate
		for (j = 0; j < NUM_CHANNELS; j = j + 1) begin : output_managers
			channel_output channel_output_m (
				.clk_i(clk),
				.rst_i(rst),
				.en_i(1'b1),
				
				.comparator_i(time_detected[j]),
				.channel_mode_i(j),
				.pulse_width_i(12'hABC),
				
				.reset_channel_i(timer_final),
				.channel_o(uo_out[j])
			);
		end
	endgenerate

endmodule
