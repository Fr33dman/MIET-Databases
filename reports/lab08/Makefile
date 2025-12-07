.PHONY: all clean

# Try to get include/lib paths from pg_config if installed (brew/apt installs ship it)
pg_inc   := $(shell pg_config --includedir 2>/dev/null)
pg_lib   := $(shell pg_config --libdir 2>/dev/null)

# Fallbacks for macOS Homebrew libpq
ifeq ($(pg_inc),)
  pg_inc = /opt/homebrew/opt/libpq/include
endif
ifeq ($(pg_lib),)
  pg_lib = /opt/homebrew/opt/libpq/lib
endif

outfile = main
CC      = gcc
CFLAGS  = -Wall -Wextra -O2 -I$(pg_inc)
LDFLAGS = -L$(pg_lib)
LDLIBS  = -lpq

all: $(outfile)

$(outfile): main.c
	$(CC) $(CFLAGS) -o $@ $< $(LDFLAGS) $(LDLIBS)

clean:
	rm -f $(outfile)

