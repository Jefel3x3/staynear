import { cva, type VariantProps } from 'class-variance-authority'
import { ArrowRight, Loader2 } from 'lucide-react'
import { Slot } from 'radix-ui'
import type { ComponentProps } from 'react'
import { Link } from 'react-router'
import { cn } from '@/utils/cn'

/**
 * Pill buttons from the redesign reference:
 *  primary — charcoal fill, white text: the one main action
 *  soft    — frosted white with ink text: a secondary action next to a primary one
 *  outline — thin warm border: tools such as Filters, Sort and table actions
 *  navy    — kept for older screens; the same charcoal fill as primary
 *  link    — ink text with an underline
 */
const buttonVariants = cva(
  'inline-flex shrink-0 items-center justify-center gap-2 whitespace-nowrap rounded-full font-semibold transition-[color,background-color,border-color,box-shadow,scale] duration-150 ease-smooth active:scale-[0.97] disabled:pointer-events-none disabled:opacity-50 [&_svg]:pointer-events-none [&_svg]:shrink-0',
  {
    variants: {
      variant: {
        primary: 'bg-charcoal text-white hover:bg-charcoal-strong',
        soft: 'frost text-ink shadow-card hover:bg-white',
        outline: 'border border-line-strong bg-white/60 text-ink hover:border-muted/50 hover:bg-white',
        navy: 'bg-charcoal text-white hover:bg-charcoal-strong',
        lavender: 'bg-lavender text-ink hover:bg-lavender-strong',
        ghost: 'text-ink hover:bg-ink/5',
        link: 'h-auto px-0 text-ink underline decoration-ink/30 underline-offset-4 hover:decoration-ink',
        danger: 'bg-danger text-white hover:bg-danger/90',
      },
      size: {
        sm: 'h-9 px-4 text-[0.8125rem] [&_svg]:size-3.5',
        md: 'h-11 px-5 text-sm [&_svg]:size-4',
        lg: 'h-13 px-6 text-[0.9375rem] [&_svg]:size-5',
        icon: 'size-11 [&_svg]:size-5',
        'icon-sm': 'size-9 [&_svg]:size-4',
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

/**
 * The reference's main action: a charcoal pill whose label is followed by a white
 * circle holding an arrow. Use it for the one action that moves the renter forward.
 * Give `to` to render it as a link.
 */
export function ArrowButton({
  children,
  className,
  to,
  ...props
}: Omit<ButtonProps, 'variant' | 'size' | 'asChild'> & { to?: string }) {
  const classes = cn('justify-between pr-1.5 pl-6', className)
  const content = (
    <>
      <span className="truncate">{children}</span>
      <span aria-hidden className="grid size-10 place-items-center rounded-full bg-white text-charcoal">
        <ArrowRight className="size-4.5" />
      </span>
    </>
  )
  if (to) {
    return (
      <Button asChild size="lg" className={classes}>
        <Link to={to}>{content}</Link>
      </Button>
    )
  }
  return (
    <Button size="lg" className={classes} {...props}>
      {content}
    </Button>
  )
}
