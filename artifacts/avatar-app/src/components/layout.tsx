import { useEffect } from "react";
import { Link, useLocation } from "wouter";
import { authStore } from "@/lib/authStore";
import { LogOut, Home, PlusCircle } from "lucide-react";
import { Button } from "@/components/ui/button";

export function Layout({ children, requireAuth = true }: { children: React.ReactNode, requireAuth?: boolean }) {
  const [, setLocation] = useLocation();
  const isAuth = authStore.isAuthenticated();

  useEffect(() => {
    if (requireAuth && !isAuth) {
      setLocation("/login");
    } else if (!requireAuth && isAuth) {
      setLocation("/");
    }
  }, [requireAuth, isAuth, setLocation]);

  if (requireAuth && !isAuth) return null;
  if (!requireAuth && isAuth) return null;

  return (
    <div className="min-h-[100dvh] w-full max-w-md mx-auto relative flex flex-col bg-background overflow-hidden shadow-2xl sm:border sm:border-border sm:rounded-3xl sm:my-8 sm:h-[850px] sm:min-h-0">
      
      {requireAuth && (
        <header className="absolute top-0 w-full z-50 p-4 flex justify-between items-center bg-gradient-to-b from-background/90 to-background/0 backdrop-blur-sm pointer-events-none">
          <div className="font-display font-bold text-lg tracking-tight text-foreground">Avatar<span className="text-primary">360</span></div>
          <Button 
            variant="ghost" 
            size="icon" 
            className="pointer-events-auto rounded-full hover:bg-black/5 dark:hover:bg-white/10"
            onClick={() => {
              authStore.clearToken();
              setLocation("/login");
            }}
          >
            <LogOut className="w-5 h-5 opacity-70" />
          </Button>
        </header>
      )}

      <main className="flex-1 flex flex-col w-full h-full relative overflow-y-auto z-10 pt-16 pb-24 scroll-smooth">
        {children}
      </main>

      {requireAuth && (
        <nav className="absolute bottom-0 w-full z-50 p-4 bg-gradient-to-t from-background via-background/90 to-background/0">
          <div className="glass-panel rounded-full mx-auto px-6 py-3 flex justify-around items-center max-w-[280px]">
            <Button variant="ghost" size="icon" className="rounded-full opacity-60 hover:opacity-100 hover:bg-black/5 dark:hover:bg-white/10" asChild>
              <Link href="/">
                <Home className="w-6 h-6" />
              </Link>
            </Button>
            
            <div className="-mt-10">
              <Button size="icon" className="w-14 h-14 rounded-full shadow-lg bg-primary hover:bg-primary/90 text-primary-foreground border-4 border-background" asChild>
                <Link href="/capture">
                  <PlusCircle className="w-8 h-8" />
                </Link>
              </Button>
            </div>
            
            <Button variant="ghost" size="icon" className="rounded-full opacity-60 hover:opacity-100 hover:bg-black/5 dark:hover:bg-white/10">
              <div className="w-6 h-6 rounded-full bg-muted border border-border" />
            </Button>
          </div>
        </nav>
      )}
    </div>
  );
}
