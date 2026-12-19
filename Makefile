TARGET_NAME = WeChatTabBarGlass.dylib
SRC = Tweak.m

CC = xcrun -sdk iphoneos clang
CFLAGS = -dynamiclib -fobjc-arc -arch arm64 -miphoneos-version-min=16.0 -O2
FRAMEWORKS = -framework UIKit -framework Foundation -framework QuartzCore -framework CoreGraphics

all: $(TARGET_NAME)

$(TARGET_NAME): $(SRC)
	$(CC) $(CFLAGS) $(FRAMEWORKS) -o $(TARGET_NAME) $(SRC)

clean:
	rm -f $(TARGET_NAME)

.PHONY: all clean
