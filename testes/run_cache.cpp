#include <iostream>
#include "cache_model.cc"
int main() {
    cxxrtl_design::p_cache__tb d;
    for(int i=0;i<1600;i++) {
        d.p_reset.set<bool>(i<2);
        d.p_clk.set<bool>(false); d.step();
        d.p_clk.set<bool>(true); d.step();
    }
    bool done=d.p_test__done.get<bool>(), fail=d.p_test__fail.get<bool>();
    std::cout<<"DONE="<<done<<" FAIL="<<fail<<"\n";
    return done && !fail ? 0 : 1;
}
