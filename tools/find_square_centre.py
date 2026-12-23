#!/usr/bin/env python3

import sys
import cv2
import numpy as np
from PIL import Image

conversion = 5.04e-3 / 4.

def load_image(path):
    img = np.array(Image.open(path), dtype=np.float32)

    if img.ndim == 3:
        img = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)

    return img


def rect_sum(ii, x, y, w, h):
    """
    Sum over rectangle [x, x+w), [y, y+h) using integral image.
    ii must be cv2.integral output, so shape is (H+1, W+1).
    """
    x2 = x + w
    y2 = y + h
    return ii[y2, x2] - ii[y, x2] - ii[y2, x] + ii[y, x]


def find_square_by_known_size(img, square_size_px, margin_px=None, blur_sigma=3.0):
    """
    Find the brightest square of known size by maximising:
        mean(inner square) - mean(outer ring)

    Returns:
        cx, cy, x, y, best_score
    """

    if margin_px is None:
        margin_px = max(4, int(round(square_size_px * 0.35)))

    # Mild blur to reduce texture/grid without losing the square
    work = cv2.GaussianBlur(img, (0, 0), blur_sigma)

    h, w = work.shape
    s = int(round(square_size_px))
    m = int(round(margin_px))

    outer = s + 2 * m
    if outer >= w or outer >= h:
        raise RuntimeError("Square size + margin too large for this image.")

    # Integral image for fast box sums
    ii = cv2.integral(work)

    best_score = -1e30
    best_x = None
    best_y = None

    inner_area = s * s
    outer_area = outer * outer
    ring_area = outer_area - inner_area

    # valid top-left of inner square
    for y in range(m, h - s - m):
        for x in range(m, w - s - m):
            inner_sum = rect_sum(ii, x, y, s, s)
            outer_sum = rect_sum(ii, x - m, y - m, outer, outer)
            ring_sum = outer_sum - inner_sum

            inner_mean = inner_sum / inner_area
            ring_mean = ring_sum / ring_area

            score = inner_mean - ring_mean

            if score > best_score:
                best_score = score
                best_x = x
                best_y = y

    cx = best_x + s / 2.0
    cy = best_y + s / 2.0

    return cx, cy, best_x, best_y, best_score, s, m


def main():
    if len(sys.argv) < 3:
        print(f"Usage: {sys.argv[0]} image_file square_size [margin_px] [--save-overlay]")
        sys.exit(1)

    image_path = sys.argv[1]
    square_size_mm = float(sys.argv[2])
    square_size_px = square_size_mm / conversion

    margin_px = None
    save_overlay = False

    for arg in sys.argv[3:]:
        if arg == "--save-overlay":
            save_overlay = True
        else:
            margin_px = float(arg)

    img = load_image(image_path)

    cx, cy, x, y, score, s, m = find_square_by_known_size(
        img,
        square_size_px=square_size_px,
        margin_px=margin_px,
        blur_sigma=3.0,
    )

    h, w = img.shape
    img_cx = w / 2.0
    img_cy = h / 2.0
    dx = cx - img_cx
    dy = cy - img_cy

#    print(f"Square size            : {s} px")
#    print(f"Square centre absolute : x={cx:.1f}, y={cy:.1f}")
#    print(f"Image centre           : x={img_cx:.1f}, y={img_cy:.1f}")
#    print(f"Relative position      : dx={dx:.1f}, dy={dy:.1f}")
#    print(f"Score                  : {score:.3f}")
    print(-dx * conversion, -dy * conversion)
    
    if save_overlay:
        img8 = cv2.normalize(img, None, 0, 255, cv2.NORM_MINMAX).astype(np.uint8)
        overlay = cv2.cvtColor(img8, cv2.COLOR_GRAY2BGR)

        # inner square
        cv2.rectangle(overlay, (x, y), (x + s, y + s), (0, 255, 0), 2)

        # outer ring boundary
        cv2.rectangle(overlay, (x - m, y - m), (x + s + m, y + s + m), (255, 0, 0), 1)

        # centre
        cv2.circle(overlay, (int(round(cx)), int(round(cy))), 5, (0, 0, 255), -1)

        cv2.imwrite("/tmp/detected_square_overlay.png", overlay)
#        print("Saved: detected_square_overlay.png")


if __name__ == "__main__":
    main()

