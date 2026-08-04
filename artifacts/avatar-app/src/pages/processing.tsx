import { useEffect } from "react";
import { useLocation, useParams } from "wouter";
import { useGetJobStatus, getGetJobStatusQueryKey } from "@workspace/api-client-react";
import { Layout } from "@/components/layout";
import { Progress } from "@/components/ui/progress";
import { Box, Layers, Zap, CheckCircle2 } from "lucide-react";

export default function Processing() {
  const [, setLocation] = useLocation();
  const params = useParams();
  const jobId = params.jobId as string;

  const { data: job } = useGetJobStatus(jobId, {
    query: {
      queryKey: getGetJobStatusQueryKey(jobId),
      refetchInterval: (query) => {
        const state = query.state.data?.status;
        if (state === "completed" || state === "failed") return false;
        return 2000;
      }
    }
  });

  useEffect(() => {
    if (job?.status === "completed" && job.modelUrl) {
      // Add a slight delay for better UX before navigation
      const t = setTimeout(() => {
        // Find modelId from somewhere? Wait, the API returns modelUrl, but what about the actual modelId?
        // Let's check `useListAvatarModels` schema... the avatar models have `id`.
        // If the viewer needs `modelId`, we can pass it, or we could just pass `jobId` to the viewer since the viewer might just use the `modelUrl`.
        // Wait, the prompt says: "navigate to /viewer/:modelId ... 3D model viewer using model-viewer ... show the modelUrl from the avatar model"
        // Let's pass the job ID and let the viewer fetch the avatar models and find the match, OR we can check if the API returns a model ID.
        // Let's check api.schemas.ts again. JobStatus only has `modelUrl`, `jobId`, `status`, `progress`, `error`.
        // If we don't have the `modelId`, we can just navigate to `/` which will show the new model, OR we can extract the model ID from the modelUrl if it's there.
        // Actually, if we just navigate to `/`, they can click it. Let's just navigate to `/viewer/job_${jobId}` and handle finding it there.
        setLocation(`/viewer/job_${jobId}`);
      }, 1500);
      return () => clearTimeout(t);
    }
  }, [job, setLocation, jobId]);

  const steps = [
    { id: "queued", label: "In Queue", icon: Box },
    { id: "processing", label: "Generating 3D Mesh", icon: Layers },
    { id: "optimizing", label: "Optimizing Textures", icon: Zap },
    { id: "completed", label: "Ready", icon: CheckCircle2 }
  ];

  let currentStepIndex = 0;
  if (job?.status === "processing") {
    currentStepIndex = job.progress && job.progress > 50 ? 2 : 1;
  } else if (job?.status === "completed") {
    currentStepIndex = 3;
  }

  return (
    <Layout>
      <div className="flex-1 flex flex-col items-center justify-center p-6 h-full text-center">
        
        <div className="w-full max-w-sm">
          <div className="relative w-48 h-48 mx-auto mb-10">
            {/* Spinning glowing orb */}
            <div className="absolute inset-0 bg-primary/20 rounded-full blur-[40px] animate-pulse" />
            <div className="absolute inset-4 border border-primary/30 rounded-full animate-[spin-slow_4s_linear_infinite]" />
            <div className="absolute inset-8 border border-accent/40 rounded-full animate-[spin-slow_3s_linear_infinite_reverse]" />
            
            <div className="absolute inset-0 flex items-center justify-center">
              <Box className="w-12 h-12 text-primary" />
            </div>
          </div>

          <h2 className="text-2xl font-display font-medium mb-2">
            {job?.status === "failed" ? "Generation Failed" : "Processing Avatar"}
          </h2>
          <p className="text-muted-foreground mb-8">
            {job?.status === "failed" 
              ? (job.error || "Something went wrong during generation.")
              : "This usually takes about a minute. Feel free to leave this page, we'll save it to your studio."}
          </p>

          {!job || job.status !== "failed" ? (
            <div className="glass-panel p-6 rounded-3xl space-y-6 text-left">
              {steps.map((step, index) => {
                const isPast = index < currentStepIndex;
                const isCurrent = index === currentStepIndex;
                const Icon = step.icon;
                
                return (
                  <div key={step.id} className={`flex items-center gap-4 transition-opacity duration-500 ${isPast || isCurrent ? 'opacity-100' : 'opacity-30'}`}>
                    <div className={`w-10 h-10 rounded-full flex items-center justify-center transition-colors ${
                      isPast ? 'bg-primary text-primary-foreground' : 
                      isCurrent ? 'bg-primary/20 text-primary border border-primary/50' : 
                      'bg-muted text-muted-foreground'
                    }`}>
                      <Icon className="w-5 h-5" />
                    </div>
                    <div className="flex-1">
                      <p className={`font-medium ${isCurrent ? 'text-primary' : 'text-foreground'}`}>{step.label}</p>
                      {isCurrent && job?.progress !== undefined && job.progress !== null && (
                        <Progress value={job.progress} className="h-1 mt-2" />
                      )}
                    </div>
                  </div>
                );
              })}
            </div>
          ) : null}
        </div>
        
      </div>
    </Layout>
  );
}
