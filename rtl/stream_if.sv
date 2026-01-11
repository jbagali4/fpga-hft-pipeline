interface stream_if #(parameter W = 128) (input logic clk);
    logic valid;
    logic ready;
    logic [W-1:0] data;
endinterface

