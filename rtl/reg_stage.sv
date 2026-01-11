module reg_stage #(parameter W = 128) (
    input logic clk,
    input logic rst_n,
    stream_if #(W) in,
    stream_if #(W) out
);

logic full;
logic [W-1:0] data_r;

// Can accept data when these conditions are met
assign in.ready = (!full || out.ready);

// Drive downstream logic
assign out.valid = full;
assign out.data = data_r;

always_ff @(posedge clk) begin
    if (!rst_n) 
      full <= 1'b0;
    else 
    begin
      // If downstream accepts data, buffer becomes empty
      if (full && out.ready)
        full <= 1'b0;
      // If upstream sends data and we can accept it
      if (in.valid && in.ready) 
      begin
        data_r <= in.data;
        full   <= 1'b1;
      end
    end 
end
endmodule

