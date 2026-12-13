import { AntdRegistry } from "@/components/AntdRegistry";
import { QueryClientProvider } from "@tanstack/react-query";
import { queryClient } from "@/lib/queryClient";
import { AppProvidersProps as Props } from "./AppProviders.interface";
import cn from "./AppProviders.module.scss";

export const AppProviders = ({ children }: Props) => (
  <div className={cn.appProviders}>
    <QueryClientProvider client={queryClient}>
      <AntdRegistry>{children}</AntdRegistry>
    </QueryClientProvider>
  </div>
);
