import { cva, type VariantProps } from 'class-variance-authority'
import { Loader2 } from 'lucide-react'
import { Slot } from 'radix-ui'
import type { ComponentProps } from 'react'
import { cn } from '@/utils/cn'

/**
 * Button styles from the references:
 *  primary — coral filled ("New property", "Send")
 *  soft    — white with a thin border and coral text: a secondary action ("Sign up", "View details")
 *  outline — white with a thin border ("Filters", "Order by", "Manage" in tables)
 *  navy    — filled navy (active segmented tab)
 *  link    — coral text only ("Clear all filters", "Duplicate property")
 */
const buttonVariants = cva(
  'inline-flex shrink-0 items-center justify-center gap-2 whitespace-nowrap rounded-sm font-medium transition-[color,background-color,border-color,box-shadow,scale] duration-150 ease-smooth active:scale-[0.97] disabled:pointer-events-none disabled:opacity-50 [&_svg]:pointer-events-none [&_svg]:shrink-0',
  {
    variants: {
      variant: {
        primary: 'bg-coral-600 text-white hover:bg-coral-700 active:bg-coral-800',
        soft: 'border border-line-strong bg-surface text-coral-700 hover:border-coral-700/40 hover:bg-page',
        outline: 'border border-line-strong bg-surface text-ink hover:bg-page hover:border-muted/40',
        navy: 'bg-navy-800 text-white hover:bg-navy-900',
        lavender: 'bg-lavender text-navy-800 hover:bg-lavender-strong',
        ghost: 'text-ink hover:bg-page',
        link: 'h-auto px-0 text-coral-700 underline-offset-4 hover:underline',
        danger: 'bg-danger text-white hover:bg-danger/90',
      },
      size: {
        sm: 'h-8 px-3 text-xs [&_svg]:size-3.5',
        md: 'h-10 px-4 text-sm [&_svg]:size-4',
        lg: 'h-12 px-6 text-[0.9375rem] [&_svg]:size-5',
        icon: 'size-10 [&_svg]:size-5',
        'icon-sm': 'size-8 [&_svg]:size-4',
      },
    },
    compoundVariants: [{ variant: 'link', className: 'h-auto px-0 active:scale-100' }],
    defaultVariants: { variant: 'primary', size: 'md' },
  },
)

export interface ButtonProps extends ComponentProps<'button'>, VariantProps<typeof buttonVariants> {
  /** Render the child element (e.g. a router Link) with button styles. */
  asChild?: boolean
  loading?: boolean
}

export function Button({ className, variant, size, asChild = false, loading = false, disabled, children, ...props }: ButtonProps) {
  const classes = cn(buttonVariants({ variant, size }), className)
  if (asChild) {
    return (
      <Slot.Root className={classes} {...props}>
        {children}
      </Slot.Root>
    )
  }
  return (
    <button type="button" className={classes} disabled={disabled || loading} aria-busy={loading || undefined} {...props}>
      {loading && <Loader2 className="animate-spin" aria-hidden />}
      {children}
    </button>
  )
}
