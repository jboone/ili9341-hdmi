#!/usr/bin/env python3

width = 320
height = 240
count = 0

for y in range(height):
    for x in range(width):
        r = (count >> 8) & 0x0f
        g = (count >> 4) & 0x0f
        b = (count >> 0) & 0x0f

        # fedcb a98765 43210
        # RRRRR GGGGGG BBBBB
        rgb_565 = (r << 12) | (g << 7) | (b << 1)

        rgb_565_h = (rgb_565 >> 8) & 0xff
        rgb_565_l = (rgb_565 >> 0) & 0xff

        print(f"1,{rgb_565_h:02x}")
        print(f"1,{rgb_565_l:02x}")

        count += 1
