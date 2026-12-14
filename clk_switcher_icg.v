`timescale 1ns/1ps

// Baseline 1: Naive 2:1 Clock MUX (injects runt pulses on async select)
module naive_clk_mux (
    input  wire clk0,
    input  wire clk1,
    input  wire sel,
    output wire clk_out
);
    assign clk_out = sel ? clk1 : clk0;
endmodule

// Solution 1: Glitch-Free Asynchronous Clock Switcher
// 2-FF posedge CDC synchronizers + negedge gating FFs guarantee make-before-break safety
module glitch_free_clk_mux (
    input  wire clk0,
    input  wire clk1,
    input  wire rst_n,
    input  wire sel,
    output wire clk_out
);
    reg sync0_p1, sync0_p2, en0_n;
    reg sync1_p1, sync1_p2, en1_n;

    // Clock Domain 0 Synchronizer & Negedge Gate Control
    always @(posedge clk0 or negedge rst_n) begin
        if (!rst_n) begin
            sync0_p1 <= 1'b0;
            sync0_p2 <= 1'b0;
        end else begin
            sync0_p1 <= (~sel) & (~en1_n);
            sync0_p2 <= sync0_p1;
        end
    end

    always @(negedge clk0 or negedge rst_n) begin
        if (!rst_n) en0_n <= 1'b0;
        else        en0_n <= sync0_p2;
    end

    // Clock Domain 1 Synchronizer & Negedge Gate Control
    always @(posedge clk1 or negedge rst_n) begin
        if (!rst_n) begin
            sync1_p1 <= 1'b0;
            sync1_p2 <= 1'b0;
        end else begin
            sync1_p1 <= sel & (~en0_n);
            sync1_p2 <= sync1_p1;
        end
    end

    always @(negedge clk1 or negedge rst_n) begin
        if (!rst_n) en1_n <= 1'b0;
        else        en1_n <= sync1_p2;
    end

    assign clk_out = (clk0 & en0_n) | (clk1 & en1_n);
endmodule

// Baseline 2: Naive Combinational AND Clock Gate (clips high pulses)
module naive_clk_gate (
    input  wire clk,
    input  wire en,
    output wire gclk
);
    assign gclk = clk & en;
endmodule

// Solution 2: Negative-Level Latch-Based Integrated Clock Gating (ICG) Cell
module latch_icg (
    input  wire clk,
    input  wire en,
    output wire gclk
);
    reg en_latched;

    // Transparent when clk=0, holds stable during clk=1 to block runt pulses
    always @(clk or en) begin
        if (!clk)
            en_latched = en;
    end

    assign gclk = clk & en_latched;
endmodule