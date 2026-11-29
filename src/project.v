`default_nettype none

module tt_um_astrok_micro_chiptune (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out
);
    localparam TONE = 2'd0, VIBRATO = 2'd1, ARPEGGIO = 2'd2, LASER = 2'd3;

    // Two stages per input for switches external to the project clock.
    (* async_reg = "true" *) reg [7:0] controls_meta, controls;
    always @(posedge clk) begin
        if (!rst_n) begin
            controls_meta <= 0;
            controls <= 0;
        end else begin
            controls_meta <= ui_in;
            controls <= controls_meta;
        end
    end
    wire [2:0] note = controls[2:0];
    wire [1:0] mode = controls[4:3];
    wire [1:0] rate = controls[6:5];
    wire gate_on = controls[7];

    reg [1:0] last_mode;
    reg [11:0] effect_timer;
    reg [3:0] step;
    // All speeds share one counter. Each faster speed ignores another MSB.
    wire effect_tick = (&effect_timer[8:0]) &&
        (effect_timer[9]  || rate == 3) &&
        (effect_timer[10] || rate[1]) &&
        (effect_timer[11] || rate != 0);

    always @(posedge clk) begin
        last_mode <= mode;
        if (!rst_n || !gate_on || mode != last_mode) begin
            effect_timer <= 0;
            step <= 0;
        end else begin
            effect_timer <= effect_timer + 1'b1;
            if (effect_tick && (mode != LASER || step != 15))
                step <= step + 1'b1;
        end
    end

    // Half-period in 64 kHz clocks. The fifth has its own rounded tuning.
    wire fifth = mode == ARPEGGIO && step[2];
    reg [6:0] half_period;
    always @* begin
        case (note)
            3'd0: half_period = fifth ? 7'd82 : 7'd122; // C4
            3'd1: half_period = fifth ? 7'd73 : 7'd109; // D4
            3'd2: half_period = fifth ? 7'd65 : 7'd97;  // E4
            3'd3: half_period = fifth ? 7'd61 : 7'd92;  // F4
            3'd4: half_period = fifth ? 7'd54 : 7'd82;  // G4
            3'd5: half_period = fifth ? 7'd49 : 7'd73;  // A4
            3'd6: half_period = fifth ? 7'd43 : 7'd65;  // B4
            3'd7: half_period = fifth ? 7'd41 : 7'd61;  // C5
        endcase
    end

    wire octave = mode == LASER || (mode == ARPEGGIO && step[3:2] == 2);
    wire [6:0] base = octave ? {1'b0, half_period[6:1]} : half_period;
    // Store the offset minus one so the reload counts through zero.
    reg [6:0] adjustment;
    always @* begin
        adjustment = -7'd1;
        case (mode)
            VIBRATO: begin
                case (step[2:0])
                    1,3: adjustment = 0;
                    2:   adjustment = 1;
                    5,7: adjustment = -7'd2;
                    6:   adjustment = -7'd3;
                    default: adjustment = -7'd1;
                endcase
            end
            LASER: adjustment = {1'b0, step, 2'b00} - 7'd1;
            default: adjustment = -7'd1;
        endcase
    end

    reg [6:0] remaining;
    reg audio_bit;
    always @(posedge clk) begin
        if (!rst_n || !gate_on) begin
            remaining <= 0;
            audio_bit <= 0;
        end else if (remaining == 0) begin
            remaining <= base + adjustment;
            audio_bit <= ~audio_bit;
        end else begin
            remaining <= remaining - 1'b1;
        end
    end

    assign uo_out = {6'b0, audio_bit, audio_bit}; // [1] scope, [0] audio
endmodule

`default_nettype wire
