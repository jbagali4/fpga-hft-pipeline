#include "Vtop_tb.h"
#include "verilated.h"
#include "verilated_timing.h"

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);

    Vtop_tb* top = new Vtop_tb;

    // Run until the SV testbench calls $finish / $fatal
    while (!Verilated::gotFinish()) {
        top->eval();
        Verilated::timeInc(1);  // advance time by 1 tick
    }

    delete top;
    return 0;
}
