`timescale 1ns/1ps
module boolean_top(
    input clk, restart, level_back, bars, ps2_clk, ps2_dat, input [5:0] sw,
    output [3:0] D0_AN, output [7:0] D0_SEG,
    output hdmi_clk_p,hdmi_clk_n, output [2:0] hdmi_tx_p,hdmi_tx_n);
    wire pixel, fast, locked;
    clock_gen clocks(clk,pixel,fast,locked);
    (* ASYNC_REG="TRUE" *) reg [2:0] startup=7;
    (* ASYNC_REG="TRUE" *) reg [8:0] meta=0, sync=0;
    always @(posedge pixel or negedge locked)
        if (!locked) startup <= 7;
        else startup <= {startup[1:0],1'b0};
    always @(posedge pixel) begin
        meta <= {restart,level_back,bars,sw};
        sync <= meta;
    end
    wire reset=startup[2];
    wire input_reset=reset || sync[8];
    wire [7:0] code;
    wire valid,error;
    wire [9:0] keyboard;
    ps2_rx rx(pixel,input_reset,ps2_clk,ps2_dat,code,valid,error);
    key_map km(pixel,input_reset,valid,error,code,keyboard);

    wire [9:0] px,py;
    wire hs,vs,de,tick;
    wire [7:0] seconds;
    wire level2_time;
    wire [23:0] rgb;
    video_timing timing(pixel,!startup[2],px,py,hs,vs,de,tick);
    game_scene scene(pixel,reset,tick,{keyboard[9:6],(keyboard[5:0]|sync[5:0])},
                     sync[8],sync[7],sync[6],px,py,seconds,level2_time,rgb);
    sevenseg timer(pixel,seconds,level2_time,D0_AN,D0_SEG);
    reg [26:0] stream;
    always @(posedge pixel) stream <= {hs,vs,de,rgb};
    // IP uses rst | !pix_clk_locked. Use a single reset synchronizer output.
    hdmi_tx_v1_0 tx(
        .pix_clk(pixel),.pix_clkx5(fast),.pix_clk_locked(!startup[2]),.rst(1'b0),
        .red(stream[23:16]),.green(stream[15:8]),.blue(stream[7:0]),
        .hsync(stream[26]),.vsync(stream[25]),.vde(stream[24]),
        .aux0_din(4'd0),.aux1_din(4'd0),.aux2_din(4'd0),.ade(1'b0),
        .TMDS_CLK_P(hdmi_clk_p),.TMDS_CLK_N(hdmi_clk_n),
        .TMDS_DATA_P(hdmi_tx_p),.TMDS_DATA_N(hdmi_tx_n));
endmodule

module clock_gen(input clk,output pixel,fast,locked);
    wire fb,feedback,slow_raw,fast_raw;
    // 100 MHz x 10 = 1 GHz VCO. Both outputs share a phase reference.
    MMCME2_BASE #(.CLKIN1_PERIOD(10.0),.CLKFBOUT_MULT_F(10.0),
        .DIVCLK_DIVIDE(1),.CLKOUT0_DIVIDE_F(40.0),.CLKOUT1_DIVIDE(8))
        mmcm(.CLKIN1(clk),.CLKFBIN(feedback),.CLKFBOUT(fb),
             .CLKOUT0(slow_raw),.CLKOUT1(fast_raw),.PWRDWN(1'b0),
             .RST(1'b0),.LOCKED(locked),.CLKFBOUTB(),.CLKOUT0B(),.CLKOUT1B(),
             .CLKOUT2(),.CLKOUT2B(),.CLKOUT3(),.CLKOUT3B(),.CLKOUT4(),.CLKOUT5(),.CLKOUT6());
    BUFG b0(.I(fb),.O(feedback));
    BUFG b1(.I(slow_raw),.O(pixel));
    BUFG b2(.I(fast_raw),.O(fast));
endmodule

module sevenseg(input clk,input [7:0] seconds,input mmss_mode,output reg [3:0] an,output reg [7:0] seg);
    reg [15:0] scan=0;
    always @(posedge clk) scan <= scan+1;
    wire [1:0] sel=scan[15:14];
    wire [6:0] legacy=seconds[6:0];
    wire [7:0] minute=seconds>=8'd180 ? 8'd3 : seconds>=8'd120 ? 8'd2 :
                      seconds>=8'd60 ? 8'd1 : 8'd0;
    wire [7:0] sec=seconds-minute*8'd60;
    wire [7:0] mtens=8'd0; // 0..3 minutes: tens is always 0
    wire [7:0] mones=minute;
    wire [7:0] stens=sec/10;
    wire [7:0] sones=sec%10;
    reg [3:0] digit;
    reg dp;
    always @* begin
        an=4'b1111; digit=0; dp=0;
        if(mmss_mode) begin
            case(sel)
                2'd0: begin an=4'b1110; digit=sones[3:0]; end
                2'd1: begin an=4'b1101; digit=stens[3:0]; end
                2'd2: begin an=4'b1011; digit=mones[3:0]; dp=1; end
                2'd3: begin an=4'b0111; digit=mtens[3:0]; end
            endcase
        end else begin
            case(sel[0])
                1'b0: begin an=4'b1110; digit=legacy%10; end
                1'b1: begin an=4'b1101; digit=legacy/10; end
            endcase
        end
    end
    always @* begin
        case(digit)
            0: seg=8'hc0; 1: seg=8'hf9; 2: seg=8'ha4; 3: seg=8'hb0;
            4: seg=8'h99; 5: seg=8'h92; 6: seg=8'h82; 7: seg=8'hf8;
            8: seg=8'h80; 9: seg=8'h90; default: seg=8'hff;
        endcase
        if(dp) seg[7]=1'b0;
    end
endmodule

