CXX ?= c++
PKG_CONFIG ?= pkg-config
CORE := ../../../src/core
CXXFLAGS += -std=c++17 -O2 -fPIC -D__CHUCK_CHUGIN__ -I$(CORE)
ASSIMP_CFLAGS := $(shell $(PKG_CONFIG) --cflags assimp)
ASSIMP_LIBS := $(shell $(PKG_CONFIG) --libs assimp)
ifneq ($(shell $(PKG_CONFIG) --exists 'OpenEXR >= 3' && echo yes),)
OPENEXR_CFLAGS := -DMODEL_CRYPTOMATTE=1 $(shell $(PKG_CONFIG) --cflags OpenEXR)
OPENEXR_LIBS := $(shell $(PKG_CONFIG) --libs OpenEXR)
endif
ifeq ($(shell uname -s),Darwin)
SHARED := -dynamiclib
else
SHARED := -shared
endif
all: ModelIO.chug
ModelIO.chug: ModelIO.cpp ModelCryptomatte.h
	$(PKG_CONFIG) --exists assimp
	$(CXX) $(CXXFLAGS) $(ASSIMP_CFLAGS) $(OPENEXR_CFLAGS) $(SHARED) -o $@ $< $(ASSIMP_LIBS) $(OPENEXR_LIBS)
clean:
	rm -f ModelIO.chug
.PHONY: all clean
