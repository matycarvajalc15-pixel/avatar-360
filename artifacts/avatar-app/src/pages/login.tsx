import { useLocation, Link } from "wouter";
import { useForm } from "react-hook-form";
import { zodResolver } from "@hookform/resolvers/zod";
import * as z from "zod";
import { useLoginUser } from "@workspace/api-client-react";
import { authStore } from "@/lib/authStore";
import { Button } from "@/components/ui/button";
import { Form, FormControl, FormField, FormItem, FormLabel, FormMessage } from "@/components/ui/form";
import { Input } from "@/components/ui/input";
import { useToast } from "@/hooks/use-toast";
import { Layout } from "@/components/layout";
import { Loader2 } from "lucide-react";

const formSchema = z.object({
  email: z.string().email(),
  password: z.string().min(8),
});

export default function Login() {
  const [, setLocation] = useLocation();
  const { toast } = useToast();
  const loginMutation = useLoginUser();

  const form = useForm<z.infer<typeof formSchema>>({
    resolver: zodResolver(formSchema),
    defaultValues: { email: "", password: "" },
  });

  function onSubmit(values: z.infer<typeof formSchema>) {
    loginMutation.mutate({ data: values }, {
      onSuccess: (res) => {
        authStore.setToken(res.token);
        toast({ title: "Welcome back!", description: `Logged in as ${res.user.name}` });
        setLocation("/");
      },
      onError: (err) => {
        toast({ 
          variant: "destructive", 
          title: "Login failed", 
          description: err.data?.error || "Unknown error occurred" 
        });
      }
    });
  }

  return (
    <Layout requireAuth={false}>
      <div className="flex-1 flex flex-col justify-center px-8 relative z-10 min-h-full">
        <div className="mb-10">
          <h1 className="text-4xl font-display font-bold mb-2">Welcome to <br/><span className="animated-gradient-text">Avatar360</span></h1>
          <p className="text-muted-foreground text-lg font-light">Your personal 3D studio.</p>
        </div>

        <Form {...form}>
          <form onSubmit={form.handleSubmit(onSubmit)} className="space-y-6">
            <FormField
              control={form.control}
              name="email"
              render={({ field }) => (
                <FormItem>
                  <FormLabel className="text-foreground/80">Email</FormLabel>
                  <FormControl>
                    <Input 
                      placeholder="name@example.com" 
                      type="email" 
                      className="h-12 bg-white/50 dark:bg-black/50 backdrop-blur-sm border-white/20 dark:border-white/10" 
                      {...field} 
                    />
                  </FormControl>
                  <FormMessage />
                </FormItem>
              )}
            />
            <FormField
              control={form.control}
              name="password"
              render={({ field }) => (
                <FormItem>
                  <FormLabel className="text-foreground/80">Password</FormLabel>
                  <FormControl>
                    <Input 
                      placeholder="••••••••" 
                      type="password" 
                      className="h-12 bg-white/50 dark:bg-black/50 backdrop-blur-sm border-white/20 dark:border-white/10" 
                      {...field} 
                    />
                  </FormControl>
                  <FormMessage />
                </FormItem>
              )}
            />
            <Button 
              type="submit" 
              className="w-full h-12 rounded-full text-base shadow-lg shadow-primary/25"
              disabled={loginMutation.isPending}
            >
              {loginMutation.isPending ? <Loader2 className="w-5 h-5 animate-spin" /> : "Sign in"}
            </Button>
          </form>
        </Form>

        <div className="mt-8 text-center text-sm text-muted-foreground">
          Don't have an account?{" "}
          <Link href="/register" className="text-primary font-medium hover:underline">
            Create one
          </Link>
        </div>
      </div>
      
      {/* Decorative background blurs */}
      <div className="absolute top-[-10%] right-[-10%] w-[80%] h-[40%] bg-primary/20 blur-[100px] rounded-full pointer-events-none -z-10"></div>
      <div className="absolute bottom-[-10%] left-[-10%] w-[80%] h-[40%] bg-accent/20 blur-[100px] rounded-full pointer-events-none -z-10"></div>
    </Layout>
  );
}
