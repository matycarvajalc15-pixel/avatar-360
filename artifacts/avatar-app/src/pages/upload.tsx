import { useEffect, useState, useRef } from "react";
import { useLocation } from "wouter";
import { authStore } from "@/lib/authStore";
import { videoStore } from "@/lib/videoStore";
import { Layout } from "@/components/layout";
import { Button } from "@/components/ui/button";
import { Progress } from "@/components/ui/progress";
import { UploadCloud, CheckCircle2, AlertCircle } from "lucide-react";
import { useToast } from "@/hooks/use-toast";

export default function Upload() {
  const [, setLocation] = useLocation();
  const { toast } = useToast();
  const blob = videoStore.getBlob();
  
  const [progress, setProgress] = useState(0);
  const [status, setStatus] = useState<"idle" | "uploading" | "success" | "error">("idle");
  const [previewUrl, setPreviewUrl] = useState<string | null>(null);
  const progressIntervalRef = useRef<NodeJS.Timeout | null>(null);

  useEffect(() => {
    if (!blob) {
      setLocation("/");
      return;
    }
    const url = URL.createObjectURL(blob);
    setPreviewUrl(url);
    
    return () => {
      URL.revokeObjectURL(url);
      if (progressIntervalRef.current) clearInterval(progressIntervalRef.current);
    };
  }, [blob, setLocation]);

  const startUpload = async () => {
    if (!blob) return;
    
    setStatus("uploading");
    setProgress(5);
    
    progressIntervalRef.current = setInterval(() => {
      setProgress(p => (p < 90 ? p + Math.random() * 10 : p));
    }, 500);

    try {
      const formData = new FormData();
      formData.append("video", blob, "capture.mp4");
      
      const res = await fetch("/api/avatar/upload", {
        method: "POST",
        body: formData,
        headers: {
          "Authorization": `Bearer ${authStore.getToken()}`
        }
      });

      if (!res.ok) {
        throw new Error("Upload failed");
      }
      const data = await res.json();
      
      if (progressIntervalRef.current) clearInterval(progressIntervalRef.current);
      setProgress(100);
      setStatus("success");
      
      setTimeout(() => {
        setLocation(`/processing/${data.jobId}`);
      }, 1000);
      
    } catch (err: any) {
      console.error(err);
      if (progressIntervalRef.current) clearInterval(progressIntervalRef.current);
      setStatus("error");
      toast({
        variant: "destructive",
        title: "Upload Failed",
        description: err.data?.error || "Could not upload video."
      });
    }
  };

  return (
    <Layout>
      <div className="flex-1 flex flex-col items-center justify-center p-6 h-full text-center">
        <div className="w-full max-w-sm glass-panel p-6 rounded-3xl relative overflow-hidden">
          
          <div className="relative aspect-[3/4] w-full rounded-2xl overflow-hidden mb-6 bg-black">
            {previewUrl && (
              <video src={previewUrl} className="w-full h-full object-cover opacity-60" autoPlay loop muted playsInline />
            )}
            
            <div className="absolute inset-0 flex flex-col items-center justify-center z-10 p-6 bg-black/40">
              {status === "idle" && (
                <>
                  <div className="w-16 h-16 rounded-full bg-white/20 backdrop-blur-md flex items-center justify-center mb-4">
                    <UploadCloud className="w-8 h-8 text-white" />
                  </div>
                  <h3 className="text-white font-medium text-lg">Ready to Upload</h3>
                  <p className="text-white/70 text-sm mt-1 mb-6">Your 360° capture is ready for processing.</p>
                  <Button size="lg" className="rounded-full w-full max-w-[200px]" onClick={startUpload}>
                    Upload Video
                  </Button>
                  <Button variant="ghost" className="text-white mt-2 hover:bg-white/20 rounded-full" onClick={() => setLocation("/capture")}>
                    Retake
                  </Button>
                </>
              )}

              {status === "uploading" && (
                <>
                  <h3 className="text-white font-medium text-lg mb-4">Uploading...</h3>
                  <Progress value={progress} className="h-2 bg-white/20 [&>div]:bg-primary w-full" />
                  <p className="text-white/70 text-sm mt-4">{Math.round(progress)}%</p>
                </>
              )}

              {status === "success" && (
                <>
                  <div className="w-16 h-16 rounded-full bg-green-500/20 backdrop-blur-md flex items-center justify-center mb-4">
                    <CheckCircle2 className="w-8 h-8 text-green-400" />
                  </div>
                  <h3 className="text-white font-medium text-lg">Upload Complete</h3>
                  <p className="text-white/70 text-sm mt-1">Starting 3D generation...</p>
                </>
              )}

              {status === "error" && (
                <>
                   <div className="w-16 h-16 rounded-full bg-destructive/20 backdrop-blur-md flex items-center justify-center mb-4">
                    <AlertCircle className="w-8 h-8 text-destructive" />
                  </div>
                  <h3 className="text-white font-medium text-lg">Upload Failed</h3>
                  <Button variant="outline" className="mt-6 text-black w-full" onClick={() => setStatus("idle")}>
                    Try Again
                  </Button>
                </>
              )}
            </div>
          </div>
        </div>
      </div>
    </Layout>
  );
}
