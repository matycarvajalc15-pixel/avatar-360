import { useState, useRef, useEffect, useCallback } from "react";
import { useLocation } from "wouter";
import { Button } from "@/components/ui/button";
import { videoStore } from "@/lib/videoStore";
import { ArrowLeft, Video, Square, Camera } from "lucide-react";
import { useToast } from "@/hooks/use-toast";

export default function Capture() {
  const [, setLocation] = useLocation();
  const { toast } = useToast();
  
  const videoRef = useRef<HTMLVideoElement>(null);
  const mediaRecorderRef = useRef<MediaRecorder | null>(null);
  const chunksRef = useRef<Blob[]>([]);
  
  const [stream, setStream] = useState<MediaStream | null>(null);
  const [isRecording, setIsRecording] = useState(false);
  const [timeLeft, setTimeLeft] = useState(30);
  const [error, setError] = useState<string | null>(null);
  const timerRef = useRef<NodeJS.Timeout | null>(null);

  const startCamera = useCallback(async () => {
    try {
      const mediaStream = await navigator.mediaDevices.getUserMedia({
        video: { facingMode: "environment", width: { ideal: 1920 }, height: { ideal: 1080 } },
        audio: false // We probably don't need audio for 3D avatar generation
      });
      setStream(mediaStream);
      if (videoRef.current) {
        videoRef.current.srcObject = mediaStream;
      }
    } catch (err) {
      console.error("Error accessing camera:", err);
      setError("Could not access the camera. Please allow permissions.");
    }
  }, []);

  useEffect(() => {
    startCamera();
    return () => {
      if (stream) {
        stream.getTracks().forEach(track => track.stop());
      }
      if (timerRef.current) clearInterval(timerRef.current);
    };
  }, []); // start once on mount

  const startRecording = useCallback(() => {
    if (!stream) return;
    
    chunksRef.current = [];
    const mimeType = MediaRecorder.isTypeSupported('video/webm;codecs=vp9') 
      ? 'video/webm;codecs=vp9' 
      : 'video/mp4';
      
    try {
      const mediaRecorder = new MediaRecorder(stream, { mimeType });
      mediaRecorderRef.current = mediaRecorder;
      
      mediaRecorder.ondataavailable = (e) => {
        if (e.data.size > 0) {
          chunksRef.current.push(e.data);
        }
      };
      
      mediaRecorder.onstop = () => {
        const blob = new Blob(chunksRef.current, { type: mimeType });
        videoStore.setBlob(blob);
        setLocation("/upload");
      };
      
      mediaRecorder.start();
      setIsRecording(true);
      setTimeLeft(30);
      
      timerRef.current = setInterval(() => {
        setTimeLeft(prev => {
          if (prev <= 1) {
            stopRecording();
            return 0;
          }
          return prev - 1;
        });
      }, 1000);
      
    } catch (err) {
      console.error("Error starting MediaRecorder:", err);
      toast({ variant: "destructive", title: "Error", description: "Could not start recording." });
    }
  }, [stream, setLocation, toast]);

  const stopRecording = useCallback(() => {
    if (mediaRecorderRef.current && mediaRecorderRef.current.state === "recording") {
      mediaRecorderRef.current.stop();
    }
    if (timerRef.current) {
      clearInterval(timerRef.current);
    }
    setIsRecording(false);
  }, []);

  const closeCamera = () => {
    if (stream) {
      stream.getTracks().forEach(track => track.stop());
    }
    setLocation("/");
  };

  return (
    <div className="fixed inset-0 z-[100] bg-black text-white flex flex-col max-w-md mx-auto sm:border sm:border-border sm:rounded-3xl sm:my-8 sm:h-[850px] sm:min-h-0 sm:relative overflow-hidden">
      {/* Header */}
      <div className="absolute top-0 w-full z-10 p-4 flex justify-between items-center bg-gradient-to-b from-black/80 to-transparent">
        <Button variant="ghost" size="icon" className="text-white hover:bg-white/20 rounded-full" onClick={closeCamera}>
          <ArrowLeft className="w-6 h-6" />
        </Button>
        <div className="font-display font-medium px-3 py-1 bg-black/50 rounded-full backdrop-blur-md">
          {isRecording ? (
            <span className="text-destructive flex items-center gap-2">
              <span className="w-2 h-2 rounded-full bg-destructive animate-pulse" />
              00:{timeLeft.toString().padStart(2, '0')}
            </span>
          ) : "360° Capture"}
        </div>
        <div className="w-10 h-10" /> {/* Spacer */}
      </div>

      {/* Video Viewfinder */}
      <div className="flex-1 relative w-full h-full bg-black flex items-center justify-center overflow-hidden">
        {error ? (
          <div className="text-center p-8">
            <Camera className="w-12 h-12 text-white/50 mx-auto mb-4" />
            <p className="text-white/80">{error}</p>
            <Button variant="outline" className="mt-4 text-black" onClick={startCamera}>Retry</Button>
          </div>
        ) : (
          <video
            ref={videoRef}
            autoPlay
            playsInline
            muted
            className="absolute min-w-full min-h-full object-cover"
          />
        )}

        {/* Circular Guide Overlay */}
        {!error && (
          <div className="absolute inset-0 pointer-events-none flex items-center justify-center">
            <div className={`w-[280px] h-[400px] border-[2px] rounded-[140px] transition-colors duration-500 ${isRecording ? 'border-destructive/80 recording-indicator' : 'border-white/40'}`}>
              <div className="absolute top-4 left-1/2 -translate-x-1/2 w-8 h-1 bg-white/50 rounded-full" />
              <div className="absolute bottom-4 left-1/2 -translate-x-1/2 w-8 h-1 bg-white/50 rounded-full" />
            </div>
            
            {/* Darken edges slightly */}
            <div className="absolute inset-0 shadow-[inset_0_0_100px_rgba(0,0,0,0.8)]" />
          </div>
        )}
      </div>

      {/* Footer Controls */}
      <div className="absolute bottom-0 w-full p-8 pb-12 flex justify-center items-center bg-gradient-to-t from-black via-black/80 to-transparent">
        {!error && (
          <button
            onClick={isRecording ? stopRecording : startRecording}
            className={`w-20 h-20 rounded-full flex items-center justify-center border-4 transition-all duration-300 ${
              isRecording 
                ? 'border-destructive bg-transparent scale-95' 
                : 'border-white bg-white/20 hover:bg-white/30 backdrop-blur-md'
            }`}
          >
            {isRecording ? (
              <Square className="w-8 h-8 text-destructive fill-destructive" />
            ) : (
              <div className="w-16 h-16 rounded-full bg-white flex items-center justify-center">
                <Video className="w-8 h-8 text-black ml-1" />
              </div>
            )}
          </button>
        )}
      </div>
    </div>
  );
}
