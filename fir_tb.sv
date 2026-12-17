
`timescale 1 ns / 10 ps

module fir_tb ();

localparam CORDIC_CLK_PERIOD = 2;       // 500 MHz CORDIC clock
localparam FIR_CLK_PERIOD = 10;         // 100 MHz FIR clock

localparam signed [15:0] PI_POS = 16'h6488;
localparam signed [15:0] PI_NEG = 16'h9B78;

localparam signed [15:0] PHASE_INC_2MHz = 200;
localparam signed [15:0] PHASE_INC_30MHz = 3000;

reg cordic_clk = 1'b0;
reg fir_clk = 1'b0;

reg phase_tvalid = 1'b0;

reg signed [15:0] phase_2MHz = 0;
reg signed [15:0] phase_30MHz = 0;

wire signed [15:0] sin_2MHz, cos_2MHz;
wire sincos_2MHz_tvalid;

wire signed [15:0] sin_30MHz, cos_30MHz;
wire sincos_30MHz_tvalid;

reg signed [15:0] noisy_signal = 0;
wire signed [15:0] filtered_signal;


// Synthesize 2MHz sine
cordic_0 cordic_inst_0 (
    .aclk                (cordic_clk),
    .s_axis_phase_tvalid (phase_tvalid),
    .s_axis_phase_tdata  (phase_2MHz),
    .m_axis_dout_tvalid  (sincos_2MHz_tvalid),
    .m_axis_dout_tdata   ({sin_2MHz, cos_2MHz})
);


// Synthesize 30MHz sine
cordic_0 cordic_inst_1 (
    .aclk                (cordic_clk),
    .s_axis_phase_tvalid (phase_tvalid),
    .s_axis_phase_tdata  (phase_30MHz),
    .m_axis_dout_tvalid  (sincos_30MHz_tvalid),
    .m_axis_dout_tdata   ({sin_30MHz, cos_30MHz})
);


// Phase sweep
always @(posedge cordic_clk)
begin
    phase_tvalid <= 1'b1;

    // Sweep phase to synthesize 2MHz sine
    if (phase_2MHz + PHASE_INC_2MHz <= PI_POS)
    begin
        phase_2MHz <= phase_2MHz + PHASE_INC_2MHz;
    end
    else
    begin
        phase_2MHz <= PI_NEG +
                      (phase_2MHz + PHASE_INC_2MHz - PI_POS);
    end

    // Sweep phase to synthesize 30MHz sine
    if (phase_30MHz + PHASE_INC_30MHz <= PI_POS)
    begin
        phase_30MHz <= phase_30MHz + PHASE_INC_30MHz;
    end
    else
    begin
        phase_30MHz <= PI_NEG +
                       (phase_30MHz + PHASE_INC_30MHz - PI_POS);
    end

end


// Create 500MHz CORDIC clock
always #(CORDIC_CLK_PERIOD/2)
    cordic_clk = ~cordic_clk;


// Create 100MHz FIR clock
always #(FIR_CLK_PERIOD/2)
    fir_clk = ~fir_clk;


// Noisy signal = 2MHz sine + 30MHz sine
// Resampled at 100MHz FIR sampling rate
always @(posedge fir_clk)
begin
    noisy_signal <= (sin_2MHz + sin_30MHz) / 2;
end


// Feed noisy signal into FIR lowpass filter
fir fir_inst (
    .clk             (fir_clk),
    .noisy_signal    (noisy_signal),
    .filtered_signal (filtered_signal)
);

// Export FIR output samples to CSV
integer csv_file;
integer sample_count = 0;

initial begin
    csv_file = $fopen("fir_output.csv", "w");
    $fdisplay(csv_file, "filtered_signal");
end

always @(negedge fir_clk)
begin
    if (sample_count < 16384)
    begin
        $fdisplay(csv_file, "%0d", $signed(filtered_signal));

        sample_count = sample_count + 1;

        if (sample_count == 16384)
            $fclose(csv_file);
    end
end

endmodule
