/*
 * Copyright (C) 2026 hy450-unchained
 * SPDX-License-Identifier: Apache-2.0
 */
package org.hy450.keystone;

import android.content.Context;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.Paint;
import android.view.View;

/**
 * Full-screen alignment pattern: a grid with a border, centre cross and circle, and the active
 * corner highlighted. SurfaceFlinger warps the whole frame, so on the wall the user sees the
 * corrected grid and squares it up against the screen edges; a circle that looks round means the
 * warp is projective-correct.
 */
final class PatternView extends View {
    private final Paint mGrid = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint mBorder = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint mMark = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint mText = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint mPanel = new Paint();
    private int mActive = -1; // 0 LT, 1 RT, 2 RB, 3 LB, -1 none
    private String[] mLines = new String[0];

    PatternView(Context c) {
        super(c);
        mGrid.setColor(0xff5a6470);
        mGrid.setStrokeWidth(2);
        mBorder.setColor(Color.WHITE);
        mBorder.setStrokeWidth(6);
        mBorder.setStyle(Paint.Style.STROKE);
        mMark.setColor(0xffffb300);
        mMark.setStyle(Paint.Style.FILL);
        mText.setColor(Color.WHITE);
        mText.setTextSize(34);
        mPanel.setColor(0xcc000000);
        setFocusable(false);
    }

    void setState(int activeCorner, String... lines) {
        mActive = activeCorner;
        mLines = lines;
        invalidate();
    }

    @Override
    protected void onDraw(Canvas c) {
        final int w = getWidth(), h = getHeight();
        c.drawColor(0xff20262e);
        final int n = 16; // 16 x 9 cells: square on a 16:9 panel
        for (int i = 1; i < n; i++) {
            float x = w * i / (float) n;
            c.drawLine(x, 0, x, h, mGrid);
        }
        for (int j = 1; j < 9; j++) {
            float y = h * j / 9f;
            c.drawLine(0, y, w, y, mGrid);
        }
        c.drawRect(3, 3, w - 3, h - 3, mBorder);
        c.drawLine(w / 2f, h / 2f - 60, w / 2f, h / 2f + 60, mBorder);
        c.drawLine(w / 2f - 60, h / 2f, w / 2f + 60, h / 2f, mBorder);
        c.drawCircle(w / 2f, h / 2f, h / 3f, mBorder);

        final float s = 90;
        if (mActive >= 0) {
            float cx = (mActive == 1 || mActive == 2) ? w : 0;
            float cy = (mActive == 2 || mActive == 3) ? h : 0;
            c.drawRect(Math.max(0, cx - s), Math.max(0, cy - s), Math.min(w, cx + s),
                    Math.min(h, cy + s), mMark);
        }

        if (mLines.length > 0) {
            final float lh = mText.getTextSize() * 1.35f;
            float maxW = 0;
            for (String l : mLines) maxW = Math.max(maxW, mText.measureText(l));
            float bw = maxW + 60, bh = lh * mLines.length + 40;
            float left = (w - bw) / 2, top = h * 0.62f;
            c.drawRect(left, top, left + bw, top + bh, mPanel);
            float y = top + 20 + mText.getTextSize();
            for (String l : mLines) {
                c.drawText(l, left + 30, y, mText);
                y += lh;
            }
        }
    }
}
