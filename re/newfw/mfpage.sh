curl -sL -A 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)' "https://www.mediafire.com/file/xcsdkexh28yf20z" -o /tmp/mfp.html
grep -oE '(href|data-scrambled-url)="[^"]{0,300}"' /tmp/mfp.html | grep -iE 'download|scrambled' | head -5
grep -oiE 'captcha|dangerous|too large|premium|not available|removed' /tmp/mfp.html | sort | uniq -c | head
