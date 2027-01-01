# X 용 24Mbps 두 번 묶기: pack.sh 들 날
A="-c:v libx264 -preset medium -b:v 23500k -maxrate 25000k -bufsize 25000k -pix_fmt yuv420p -profile:v high"
ffmpeg -v error -y -i $1 $A -pass 1 -passlogfile $2.p -an -f mp4 /dev/null
ffmpeg -v error -y -i $1 $A -pass 2 -passlogfile $2.p -c:a copy -movflags +faststart $2; rm -f $2.p*
