// Module that monitors the input and starts the timer
// input_mode_i[2]: Auto-start
// input_mode_i[1]: 0 = level, 1 = pulse
// input_mode_i[0]: 0 = posedge, 1 = negedge
module timer_starter (
	input wire clk_i,
	input wire rst_i,
	input wire en_i,
	
	input wire timer_start_i,
	input wire [2:0] input_mode_i,
	output wire timer_start_o
);

	// Monitor for pulses
	logic timer_start_depolarized = timer_start_i ^ input_mode_i[0];
	logic timer_start_depolarized_q;
	logic start_pulse_detected;
	
	always_ff @(posedge clk_i) begin
		if (rst_i) begin
			start_pulse_detected <= 0;
			timer_start_depolarized_q <= 0;
		end else if (en_i) begin
			start_pulse_detected = (~timer_start_depolarized & timer_start_depolarized_q);
			timer_start_depolarized_q <= timer_start_depolarized;
		end else begin
			start_pulse_detected <= start_pulse_detected;
			timer_start_depolarized_q <= timer_start_depolarized_q;
		end
	end // always_ff @(posedge clk_i)
	
	// Output
	assign timer_start_o = input_mode_i[2] | (input_mode_i[1] ? start_pulse_detected : timer_start_depolarized);

endmodule // timer_starter

// A variable-width timer with a loop/no loop flag
module loopable_timer #(parameter TIMER_WIDTH = 32) (
	input wire clk_i,
	input wire rst_i,
	input wire en_i,
	
	input wire timer_loop_i,
	input wire timer_start_i,
	
	input wire [TIMER_WIDTH - 1:0] max_val_i,
	
	output wire [TIMER_WIDTH - 1:0] timer_val_o,
	output wire timer_final_o
	
);

	// Timer
	logic [TIMER_WIDTH - 1:0] timer_val;
	
	always_ff @(posedge clk_i) begin
		if (rst_i) begin
			timer_val <= 0;
		end else if (en_i) begin
			if (timer_val == max_val_i) begin
				timer_val <= timer_loop_i ? 0 : timer_val;
			end else if (timer_val == 0) begin
				timer_val <= (timer_start_i | timer_loop_i) ? timer_val + 1 : timer_val;
			end else begin
				timer_val <= timer_val + 1;
			end
		end else begin
			timer_val <= timer_val;
		end
	end // always_ff @(posedge clk_i)
	
	// Output
	assign timer_val_o = timer_val;
	assign timer_final_o = (timer_val_o == max_val_i);

endmodule // loopable_timer

// Timer comparator that indicates when times are detected
module time_detector_arrayed #(parameter NUM_CHANNELS = 8, TIMER_WIDTH = 32) (
	input wire en_i,
	input wire [TIMER_WIDTH - 1:0] time_i,
	input wire [NUM_CHANNELS - 1:0] check_times_i [TIMER_WIDTH - 1:0],
	output wire [NUM_CHANNELS - 1:0] time_detected_o
);

	// Output comparators
	genvar i;
	generate
		for (i = 0; i < NUM_CHANNELS; i++) begin : comparators
			assign time_detected_o[i] = (check_times_i[i] == time_i);
		end
	endgenerate

endmodule // time_detector_arrayed

// Timer comparator that indicates when a time is detected
module time_detector #(TIMER_WIDTH = 32) (
	input wire en_i,
	input wire [TIMER_WIDTH - 1:0] time_i,
	input wire [TIMER_WIDTH - 1:0] check_time_i,
	output wire time_detected_o
);

	// Output comparators
	assign time_detected_o = (check_time_i == time_i);

endmodule // time_detector

// Module that converts timer comparater outputs to channel outputs
// Modes:
//  3'b00X: Step
//  3'b01X: Pulse
//  3'b1XX: Clock
//  3'bXX0: Non-inverted output
//  3'bXX1: Inverted output
module channel_output #(parameter CLOCK_WIDTH = 12) (
	input wire clk_i,
	input wire rst_i,
	input wire en_i,
	
	input wire comparator_i,
	input wire [2:0] channel_mode_i,
	input wire [CLOCK_WIDTH - 1:0] pulse_width_i,
	
	input wire reset_channel_i,
	output wire channel_o
);

	// Output
	logic channel_val;
	assign channel_o = (channel_val & ((channel_mode_i[2:1] == 2'b0) ? 1'b1 : ~timer_reset_channel)) ^ channel_mode_i[0];
	
	// Output generator
	always_ff @(posedge clk_i) begin
		if (rst_i) begin
			channel_val <= 0;
		end else if (en_i) begin
			if (reset_channel_i) begin
				channel_val <= 0;
			end else if (comparator_i) begin
				channel_val <= 1;
			end else begin
				channel_val <= channel_val;
			end
		end else begin
			channel_val <= channel_val;
		end
	end // always_ff @(posedge clk_i)
	
	// Pulse timer
	logic [CLOCK_WIDTH - 1:0] timer_val;
	logic timer_reset_channel;
	
	always_ff @(posedge clk_i) begin
		if (rst_i) begin
			timer_val <= 0;
			timer_reset_channel <= 0;
		end else if (en_i) begin
			if (reset_channel_i) begin
				timer_val <= 0;
			end else if (timer_val == pulse_width_i) begin
				timer_val <= channel_mode_i[2] ? 0 : timer_val;
			end begin
				timer_val <= timer_val + 1;
			end
		end else begin
			timer_val <= timer_val;
		end
	end // always_ff @(posedge clk_i)

endmodule // channel_output


