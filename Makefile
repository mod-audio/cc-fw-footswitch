CC := arm-none-eabi-gcc

# tools definitions
OBJCOPY = arm-none-eabi-objcopy
SIZE = arm-none-eabi-size
CHECKSUM = tools/checksum
ISP = tools/nxp-usb-isp

# project definitions
PROJECT = footswitch
SRC_DIR = src
OUT_DIR = out

# cpu definitions
CPU = LPC11U24
CPU_SERIES = LPC11Uxx
CPU_CORE=cortex-m0

CFLAGS += -Os -fsingle-precision-constant -s -ffast-math -fdelete-null-pointer-checks -flto

# include directories
INC = -I$(SRC_DIR) -I$(SRC_DIR)/cpu/$(CPU_SERIES) -I$(SRC_DIR)/cc

# cpu related flags
CPU_FLAGS = -mthumb -mcpu=$(CPU_CORE)

# general flags
CFLAGS += $(INC) -Wall -Wextra -Wpointer-arith -Wredundant-decls -std=gnu99
CFLAGS += -fno-builtin -ffunction-sections -fdata-sections
# lpcopen required definitions
CFLAGS += -DCORE_M0
ifeq ($(CCC_ANALYZER_OUTPUT_FORMAT),)
CFLAGS += $(CPU_FLAGS)
else
CFLAGS += -DCCC_ANALYZER -Wshadow -Wno-attributes -m32
endif

# linker files
MAP_FILE    = $(OUT_DIR)/$(PROJECT).map
LINKER_FILE = $(SRC_DIR)/cpu/$(CPU_SERIES)/$(CPU).ld

# linker flags
LDFLAGS += -nostdlib
LDFLAGS += -Xlinker --gc-sections
ifeq ($(CCC_ANALYZER_OUTPUT_FORMAT),)
LDFLAGS += -T $(LINKER_FILE) -Xlinker -Map=$(MAP_FILE)
LDFLAGS += $(CPU_FLAGS) -specs=nano.specs
LDFLAGS += -Wl,--start-group -Wl,--gc-sections -lgcc -lc -lm -lrdimon -Wl,--end-group -Wl,--print-memory-usage
else
LDFLAGS += -lc -lm -m32
endif

# libraries
LIBS =

# source and object files
SRC = $(wildcard $(SRC_DIR)/*.c)
SRC += $(wildcard $(SRC_DIR)/cpu/$(CPU_SERIES)/*.c) $(wildcard $(SRC_DIR)/cc/*.c)
ASM = $(wildcard $(SRC_DIR)/cpu/$(CPU_SERIES)/*.s)
OBJ = $(SRC:.c=.o) $(ASM:.s=.o)
# Only these two translation units need the single-page setting.
# Use distinct objects and output directories so profiles can be alternated.
ifeq ($(FOUR_SWITCHES),1)
OUT_DIR = out-four
OBJ := $(filter-out src/main.o src/settings.o,$(OBJ)) src/main.four.o src/settings.four.o
endif
ELF = $(OUT_DIR)/$(PROJECT).elf

# rules
all: prebuild $(ELF)

prebuild:
	@echo $(SRC)
	@mkdir -p $(OUT_DIR)

$(ELF): $(OBJ)
	$(CC) $(OBJ) $(LDFLAGS) $(LIBS) -o $@
ifeq ($(CCC_ANALYZER_OUTPUT_FORMAT),)
	$(OBJCOPY) -O binary $@ $(@:.elf=.bin)
	$(CHECKSUM) $(@:.elf=.bin)
	$(SIZE) $@
endif

%.four.o: %.c
	$(CC) $(CFLAGS) -DFOOTEX_FOUR_SWITCHES -o $@ -c $<

%.o: %.c
	$(CC) $(CFLAGS) -o $@ -c $<

# ignore warnings for 3rd-party CPU code
src/cpu/%.o: src/cpu/%.c
	$(CC) $(CFLAGS) -o $@ -c $< -Wno-unused-parameter -Wno-implicit-fallthrough

%.o: %.s
	$(CC) -c -x assembler-with-cpp $(CFLAGS) -o "$@" "$<"

install: all
	$(ISP) $(OUT_DIR)/$(PROJECT).bin

clean:
	rm -rf $(OBJ) $(OUT_DIR)
