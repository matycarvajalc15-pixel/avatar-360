import { useEffect, useState } from "react";
import { useParams, Link, useLocation } from "wouter";
import { useListAvatarModels, getListAvatarModelsQueryKey } from "@workspace/api-client-react";
import { Layout } from "@/components/layout";
import { Button } from "@/components/ui/button";
import { ArrowLeft, Share, Download, Maximize } from "lucide-react";
import { useToast } from "@/hooks/use-toast";

declare global {
  namespace JSX {
    interface IntrinsicElements {
      'model-viewer': any;
    }
  }
}

export default function Viewer() {
  const params = useParams();
  const [, setLocation] = useLocation();
  const { toast } = useToast();
  const { data: models, isLoading } = useListAvatarModels({ 
    query: { queryKey: getListAvatarModelsQueryKey() } 
  });
  
  const [isFullscreen, setIsFullscreen] = useState(false);
  
  // The ID can be an actual model ID, or "job_<jobId>" if we just came from processing
  const routeId = params.modelId as string;
  let isJobId = routeId.startsWith("job_");
  const parsedId = isJobId ? routeId.replace("job_", "") : routeId;

  const model = models?.find(m => isJobId ? m.jobId === parsedId : m.id === parsedId);

  useEffect(() => {
    if (!isLoading && !model && models && models.length > 0) {
      // If we can't find it, maybe the list isn't updated yet.
      // But for simplicity, we just stay or go back.
    }
  }, [isLoading, model, models]);

  if (isLoading) {
    return (
      <Layout>
        <div className="flex-1 flex items-center justify-center">
          <div className="w-8 h-8 rounded-full border-2 border-primary border-t-transparent animate-spin" />
        </div>
      </Layout>
    );
  }

  if (!model) {
    return (
      <Layout>
        <div className="flex-1 flex flex-col items-center justify-center p-6 text-center">
          <h2 className="text-xl font-medium mb-2">Model not found</h2>
          <p className="text-muted-foreground mb-6">This avatar might have been deleted or is still processing.</p>
          <Button onClick={() => setLocation("/")}>Go Home</Button>
        </div>
      </Layout>
    );
  }

  const handleShare = async () => {
    if (navigator.share) {
      try {
        await navigator.share({
          title: `Avatar 360: ${model.name}`,
          text: 'Check out my 3D Avatar!',
          url: window.location.href,
        });
      } catch (err) {
        // user cancelled or error
      }
    } else {
      navigator.clipboard.writeText(window.location.href);
      toast({ title: "Link copied to clipboard" });
    }
  };

  return (
    <div className="fixed inset-0 z-50 bg-background text-foreground flex flex-col max-w-md mx-auto sm:border sm:border-border sm:rounded-3xl sm:my-8 sm:h-[850px] sm:min-h-0 sm:relative overflow-hidden">
      
      {/* Header */}
      <header className="absolute top-0 w-full z-10 p-4 flex justify-between items-center bg-gradient-to-b from-background/80 to-transparent pointer-events-none">
        <Button variant="ghost" size="icon" className="pointer-events-auto rounded-full bg-background/50 backdrop-blur-md border border-border" onClick={() => setLocation("/")}>
          <ArrowLeft className="w-5 h-5" />
        </Button>
        <div className="font-display font-medium px-4 py-2 bg-background/50 rounded-full backdrop-blur-md border border-border pointer-events-auto shadow-sm">
          {model.name}
        </div>
        <Button variant="ghost" size="icon" className="pointer-events-auto rounded-full bg-background/50 backdrop-blur-md border border-border" onClick={() => setIsFullscreen(!isFullscreen)}>
          <Maximize className="w-4 h-4" />
        </Button>
      </header>

      {/* 3D Viewer */}
      <div className="flex-1 w-full h-full relative bg-muted/30">
        <model-viewer
          src={model.modelUrl}
          alt={model.name}
          auto-rotate
          camera-controls
          ar
          ar-modes="webxr scene-viewer quick-look"
          shadow-intensity="1"
          exposure="1"
          style={{ width: "100%", height: "100%", backgroundColor: "transparent" }}
        />
        
        {/* Subtle vignette for depth */}
        <div className="absolute inset-0 pointer-events-none shadow-[inset_0_0_100px_rgba(0,0,0,0.05)] dark:shadow-[inset_0_0_100px_rgba(0,0,0,0.5)]" />
      </div>

      {/* Footer Tools */}
      <div className="absolute bottom-0 w-full p-6 pb-10 bg-gradient-to-t from-background via-background/90 to-transparent pointer-events-none">
        <div className="flex justify-center gap-4 pointer-events-auto">
          <Button variant="outline" className="rounded-full shadow-lg h-12 px-6 bg-background/80 backdrop-blur-md" onClick={handleShare}>
            <Share className="w-4 h-4 mr-2" /> Share
          </Button>
          <Button className="rounded-full shadow-lg h-12 px-6 bg-primary text-primary-foreground hover:bg-primary/90">
            <Download className="w-4 h-4 mr-2" /> Download
          </Button>
        </div>
      </div>
    </div>
  );
}
