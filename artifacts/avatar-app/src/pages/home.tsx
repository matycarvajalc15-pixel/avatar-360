import { Link } from "wouter";
import { useListAvatarModels, getListAvatarModelsQueryKey } from "@workspace/api-client-react";
import { Layout } from "@/components/layout";
import { Button } from "@/components/ui/button";
import { PlusCircle, Box, ScanLine } from "lucide-react";
import { format } from "date-fns";

export default function Home() {
  const { data: models, isLoading } = useListAvatarModels({ 
    query: { queryKey: getListAvatarModelsQueryKey() } 
  });

  return (
    <Layout>
      <div className="px-6 py-4 flex flex-col h-full">
        
        <div className="mb-6 mt-4">
          <h1 className="text-3xl font-display font-semibold">Your Studio</h1>
          <p className="text-muted-foreground">Manage and view your 3D captures</p>
        </div>

        {isLoading ? (
          <div className="grid grid-cols-2 gap-4">
            {[1,2,3,4].map(i => (
              <div key={i} className="aspect-[4/5] rounded-2xl bg-black/5 dark:bg-white/5 animate-pulse" />
            ))}
          </div>
        ) : !models || models.length === 0 ? (
          <div className="flex-1 flex flex-col items-center justify-center text-center px-4 -mt-16">
            <div className="w-24 h-24 rounded-full bg-primary/10 flex items-center justify-center mb-6">
              <ScanLine className="w-12 h-12 text-primary" />
            </div>
            <h2 className="text-2xl font-display font-medium mb-2">No avatars yet</h2>
            <p className="text-muted-foreground mb-8">
              Capture a 360° video of yourself or an object to generate a lifelike 3D model.
            </p>
            <Button size="lg" className="rounded-full shadow-lg shadow-primary/25 h-14 px-8 text-base" asChild>
              <Link href="/capture">
                <PlusCircle className="w-5 h-5 mr-2" />
                New Capture
              </Link>
            </Button>
          </div>
        ) : (
          <div className="grid grid-cols-2 gap-4 pb-12">
            {models.map(model => (
              <Link key={model.id} href={`/viewer/${model.id}`}>
                <div className="group relative aspect-[4/5] rounded-3xl glass-panel overflow-hidden cursor-pointer transition-transform active:scale-95">
                  <div className="absolute inset-0 bg-gradient-to-t from-black/60 via-black/0 to-black/0 z-10" />
                  
                  {/* Thumbnail / Model viewer placeholder */}
                  {model.modelUrl ? (
                    <img 
                      src={`${model.modelUrl}?thumbnail=true`} 
                      className="w-full h-full object-cover bg-black/5" 
                      alt={model.name}
                      onError={(e) => {
                        // fallback if thumbnail doesn't exist
                        e.currentTarget.style.display = 'none';
                        e.currentTarget.parentElement?.querySelector('.fallback-icon')?.classList.remove('hidden');
                      }}
                    />
                  ) : null}
                  <div className={`fallback-icon absolute inset-0 flex items-center justify-center bg-black/5 dark:bg-white/5 ${model.modelUrl ? 'hidden' : ''}`}>
                    <Box className="w-12 h-12 text-muted-foreground/50" />
                  </div>

                  <div className="absolute bottom-0 left-0 w-full p-4 z-20">
                    <h3 className="text-white font-medium truncate text-sm">{model.name}</h3>
                    <p className="text-white/70 text-xs">{format(new Date(model.date), "MMM d, yyyy")}</p>
                  </div>
                </div>
              </Link>
            ))}
          </div>
        )}
      </div>
      
      {/* Decorative background */}
      <div className="fixed top-0 left-0 w-full h-full pointer-events-none -z-10 bg-gradient-to-br from-background via-background to-primary/5"></div>
    </Layout>
  );
}
