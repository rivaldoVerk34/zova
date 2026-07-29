/**
 * Design System & Architecture Type Definitions
 * Expanded for Full Enterprise Platform (Auth, Wallet, AI Assistant, Live, Donations)
 */

export type ThemeMode = 'light' | 'dark' | 'system';

export type ComponentVariant = 'primary' | 'secondary' | 'outline' | 'ghost' | 'danger' | 'success';
export type ComponentSize = 'sm' | 'md' | 'lg';

export interface UserProfile {
  id: string;
  email: string;
  fullName: string;
  avatarUrl: string;
  role: 'user' | 'merchant' | 'admin';
  walletBalance: number;
  currency: string;
}

export interface AuthState {
  isAuthenticated: boolean;
  user: UserProfile | null;
  token: string | null;
}

export interface WalletTransaction {
  id: string;
  type: 'deposit' | 'donation' | 'purchase' | 'gift' | 'withdrawal';
  amount: number;
  description: string;
  status: 'completed' | 'pending' | 'failed';
  timestamp: string;
  recipient?: string;
}

export interface CharityCampaign {
  id: string;
  title: string;
  organization: string;
  targetAmount: number;
  raisedAmount: number;
  donorsCount: number;
  category: string;
  imageUrl: string;
  description: string;
}

export interface ChatMessage {
  id: string;
  sender: 'user' | 'assistant';
  text: string;
  timestamp: string;
}

export interface ButtonProps {
  id?: string;
  label: string;
  variant?: ComponentVariant;
  size?: ComponentSize;
  isLoading?: boolean;
  isDisabled?: boolean;
  iconLeft?: string;
  iconRight?: string;
  ariaLabel?: string;
  onClick?: (event: MouseEvent) => void;
}

export interface InputProps {
  id: string;
  label: string;
  placeholder?: string;
  type?: 'text' | 'email' | 'password' | 'search' | 'number';
  value?: string;
  error?: string;
  helperText?: string;
  isDisabled?: boolean;
  isRequired?: boolean;
  onChange?: (value: string) => void;
  onClear?: () => void;
}

export interface BadgeProps {
  label: string;
  variant?: 'success' | 'warning' | 'error' | 'info' | 'neutral';
  pulse?: boolean;
}

export type ViewState = 'loading' | 'empty' | 'error' | 'success';

export interface ProductItem {
  id: string;
  title: string;
  category: string;
  price: number;
  rating: number;
  stock: number;
  status: 'in_stock' | 'low_stock' | 'out_of_stock';
  imageUrl: string;
  description: string;
}

export interface ApiResponse<T> {
  success: boolean;
  data?: T;
  error?: {
    code: string;
    message: string;
    details?: string;
  };
  meta?: {
    timestamp: string;
    request_id: string;
  };
}
