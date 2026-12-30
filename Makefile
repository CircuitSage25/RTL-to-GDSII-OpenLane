.DEFAULT_GOAL := verify
SHELL := /bin/bash
.SHELLFLAGS := -euo pipefail -c
.PHONY: verify clean
clean:
	rm -rf build

OL := build/OpenLane
DESIGN := $(OL)/designs/event_counter
RUN := $(DESIGN)/runs/openlane_test
export PDK := sky130A
export PDK_ROOT := $(CURDIR)/build/pdk
export STD_CELL_LIBRARY := sky130_fd_sc_hd
export ROUTING_CORES := 2
verify:
	mkdir -p build
	iverilog -g2012 -s tb -o build/test rtl/event_counter.v tb/bench.sv
	vvp build/test | tee build/summary.txt
	yosys -ql build/synthesis.txt -p 'read_verilog rtl/event_counter.v; synth -top event_counter; check -assert; write_verilog -noattr build/net.v'
	iverilog -g2012 -s tb -o build/net build/net.v tb/bench.sv
	vvp build/net | tee build/post.txt
	diff build/summary.txt build/post.txt
.PHONY: setup layout
setup:
	mkdir -p build/pdk
	test -d $(OL)/.git || git clone -q --depth=1 -b 2023.11.03 https://github.com/The-OpenROAD-Project/OpenLane.git $(OL)
	git -C $(OL) describe --tags --exact-match | grep -x 2023.11.03
	$(MAKE) -C $(OL) pull-openlane
	$(MAKE) -C $(OL) pdk
layout:
	mkdir -p $(DESIGN) build/export
	cp rtl/event_counter.v openlane/config.json $(DESIGN)/
	$(MAKE) -C $(OL) test TEST_DESIGN=event_counter | tee build/flow.log
	test -s $(RUN)/results/signoff/event_counter.gds
	cp $(RUN)/results/signoff/event_counter.gds build/export/
	cp -r $(RUN)/reports build/export/
	cat $(RUN)/reports/metrics.csv
	ls -R $(RUN)/reports/signoff
	python3 scripts/layout.py $(RUN)

.PHONY: evidence
evidence:
	mkdir -p build/report
	cp build/summary.txt build/report/
	/usr/bin/python3 scripts/reference.py
	timeout -k 5 35 xvfb-run -a -s '-screen 0 1600x850x24' bash scripts/capture.sh
