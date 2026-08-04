import { useLocation, Link } from "wouter";
import { useForm } from "react-hook-form";
import { zodResolver } from "@hookform/resolvers/zod";
import * as z from "zod";
import { useRegisterUser } from "@workspace/api-client-react";
import { authStore } from "@/lib/authStore";
import { Button } from "@/components/ui/button";
import { Form, FormControl, FormField, FormItem, FormLabel, FormMessage } from "@/components/ui/form";
import { Input } from "@/components/ui/input";
import { useToast } from "@/hooks/use-toast";
import { Layout } from "@/components/layout";
import { Loader2, ArrowLeft } from "lucide-react";

const formSchema = z.object({
  name: z.string().min(1, "Name is required"),
  email: z.string().email(),
  password: z.string().min(8, "Password must be at least 8 characters"),
});

export default function Register() {
  const [, setLocation] = useLocation();
  const { toast } = useToast();
  const registerMutation = useRegisterUser();

  const form = useForm<z.infer<typeof formSchema>>({
    resolver: zodResolver(formSchema),
    defaultValues: { name: "", email: "", password: "" },
  });

  function onSubmit(values: z.infer<typeof formSchema>) {
    registerMutation.mutate({ data: values }, {
      onSuccess: (res) => {
        authStore.setToken(res.token);
        toast({ title: "Account created!", description: `Welcome, ${res.user.name}` });
        setLocation("/");
      },
      onError: (err) => {
        toast({ 
          variant: "destructive", 
          title: "Registration failed", 
          description: err.data?.error || "Unknown error occurred" 
        });
      }
    });
  }

  return (
    <Layout requireAuth={false}>
      <div className="absolute top-4 left-4 z-20">
        <Button variant="ghost" size="icon" className="rounded-full" asChild>
          <Link href="/login"><ArrowLeft className="w-5 h-5" /></Link>
        </Button>
      </div>

      <div className="flex-1 flex flex-col justify-center px-8 relative z-10 min-h-full">
        <div className="mb-10 mt-8">
          <h1 className="text-3xl font-display font-bold mb-2">Create Account</h1>
          <p className="text-muted-foreground font-light">Join Avatar360 to build your 3D presence.</p>
        </div>

        <Form {...form}>
          <form onSubmit={form.handleSubmit(onSubmit)} className="space-y-5">
            <FormField
              control={form.control}
              name="name"
              render={({ field }) => (
                <FormItem>
                  <FormLabel className="text-foreground/80">Full Name</FormLabel>
                  <FormControl>
                    <Input 
                      placeholder="Jane Doe" 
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
              className="w-full h-12 rounded-full text-base shadow-lg shadow-primary/25 mt-4"
              disabled={registerMutation.isPending}
            >
              {registerMutation.isPending ? <Loader2 className="w-5 h-5 animate-spin" /> : "Sign up"}
            </Button>
          </form>
        </Form>
      </div>
      
      {/* Decorative background blurs */}
      <div className="absolute top-[-10%] right-[-10%] w-[80%] h-[40%] bg-accent/20 blur-[100px] rounded-full pointer-events-none -z-10"></div>
      <div className="absolute bottom-[-10%] left-[-10%] w-[80%] h-[40%] bg-primary/20 blur-[100px] rounded-full pointer-events-none -z-10"></div>
    </Layout>
  );
}
