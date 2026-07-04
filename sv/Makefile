# configuration
SHELL = /bin/sh
FPGA_PKG = sg48
FPGA_TYPE = up5k
PCF = icebreaker.pcf

# included modules
PATH_LIB = lib
ADD_SRC += top.sv
ADD_SRC += cmd.sv
ADD_SRC += fb.sv
ADD_SRC += fb_addr.sv
ADD_SRC += spi_peripheral.sv
ADD_SRC += ${PATH_LIB}/clock/ice40/clock_480p.sv
ADD_SRC += ${PATH_LIB}/clock/xd.sv
#ADD_SRC += ${PATH_LIB}/display/clut_simple.sv
ADD_SRC += ${PATH_LIB}/display/display_480p.sv
#ADD_SRC += ${PATH_LIB}/display/linebuffer_simple.sv
ADD_SRC += ${PATH_LIB}/maths/divu_int.sv
#ADD_SRC += ${PATH_LIB}/memory/bram_sdp.sv

ice40: ice40.rpt ice40.bin

%.json: top_%.sv $(ADD_SRC)
	yosys -ql $(basename $@)-yosys.log -p 'synth_ice40 -abc9 -device u -top top_$(basename $@) -json $@' $< $(ADD_SRC)

%.asc: %.json
	nextpnr-ice40 --${FPGA_TYPE} --package ${FPGA_PKG} --json $< --pcf ${PCF} --asc $@ --randomize-seed --detailed-timing-report --opt-timing

%.rpt: %.asc
	icetime -d ${FPGA_TYPE} -mtr $@ $<

%.bin: %.asc
	icepack $< $(subst top_,,$@)

all: ice40

clean:
	rm -f *.json *.asc *.rpt *.bin *yosys.log

.PHONY: all clean
