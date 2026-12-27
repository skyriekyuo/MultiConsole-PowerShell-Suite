TARGET := SAGA-CT-Client
BUILD := build
SOURCES := source
ARCH := -march=armv6k -mtune=mpcore -mfloat-abi=hard -mtp=soft
CFLAGS := -g -Wall -O2 -mword-relocations -ffunction-sections $(ARCH) -D__3DS__
LDFLAGS = -specs=3dsx.specs -g $(ARCH)
LIBS := -lctru -lm
LIBDIRS := $(CTRULIB)
include $(DEVKITARM)/3ds_rules