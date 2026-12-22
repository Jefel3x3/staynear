import { X } from 'lucide-react'
import { Dialog as DialogPrimitive } from 'radix-ui'
import { useRef, type ComponentProps, type ReactNode } from 'react'
import { cn } from '@/utils/cn'

export const Dialog = DialogPrimitive.Root
export const DialogTrigger = DialogPrimitive.Trigger
export const DialogClose = DialogPrimitive.Close

type FocusEvent = Parameters<NonNullable<ComponentProps<typeof DialogPrimitive.Content>['onOpenAutoFocus']>>[0]

/**
 * Radix returns focus to a Dialog.Trigger. Many dialogs here open from state instead
 * (a URL param, a store), so remember what had focus and go back to it on close.
 */
function useReturnFocus(props: Pick<ComponentProps<typeof DialogPrimitive.Content>, 'onOpenAutoFocus' | 'onCloseAutoFocus'>) {
  const returnTo = useRef<HTMLElement | null>(null)
  return {
    onOpenAutoFocus: (event: FocusEvent) => {
      returnTo.current = document.activeElement instanceof HTMLElement ? document.activeElement : null
      props.onOpenAutoFocus?.(event)
    },
    onCloseAutoFocus: (event: FocusEvent) => {
      props.onCloseAutoFocus?.(event)
      const target = returnTo.current
      if (!event.defaultPrevented && target?.isConnected && target !== document.body) {
        event.preventDefault()
        target.focus()
      }
    },
  }
}

function Overlay({ className, ...props }: ComponentProps<typeof DialogPrimitive.Overlay>) {
  return (
    <DialogPrimitive.Overlay
      className={cn(
        'fixed inset-0 z-50 bg-charcoal-strong/50 duration-200 data-[state=closed]:animate-out data-[state=closed]:fade-out-0 data-[state=open]:animate-in data-[state=open]:fade-in-0',
        className,
      )}
      {...props}
    />
  )
}

interface DialogContentProps extends Omit<ComponentProps<typeof DialogPrimitive.Content>, 'title'> {
  title: ReactNode
  description?: ReactNode
  /** Small line above the title, like the property name in the applicant modal */
  eyebrow?: ReactNode
  hideTitle?: boolean
  footer?: ReactNode
}

/** Centered modal on desktop; slides up from the bottom on phones. */
export function DialogContent({ className, title, description, eyebrow, hideTitle, footer, children, ...props }: DialogContentProps) {
  const focus = useReturnFocus(props)
  return (
    <DialogPrimitive.Portal>
      <Overlay />
      <DialogPrimitive.Content
        className={cn(
          'fixed z-50 flex max-h-[92dvh] w-full flex-col overflow-hidden bg-panel-solid shadow-raised focus:outline-none',
          'inset-x-0 bottom-0 rounded-t-[28px] sm:inset-auto sm:top-1/2 sm:left-1/2 sm:max-w-lg sm:-translate-x-1/2 sm:-translate-y-1/2 sm:rounded-[28px]',
          'duration-300 ease-panel sm:duration-200 sm:ease-smooth',
          'data-[state=open]:animate-in data-[state=open]:slide-in-from-bottom-8 sm:data-[state=open]:slide-in-from-bottom-2 sm:data-[state=open]:zoom-in-[0.97] data-[state=open]:fade-in-0',
          'data-[state=closed]:animate-out data-[state=closed]:slide-out-to-bottom-8 sm:data-[state=closed]:slide-out-to-bottom-0 sm:data-[state=closed]:zoom-out-[0.97] data-[state=closed]:fade-out-0',
          className,
        )}
        {...props}
        {...focus}
      >
        <div className={cn('flex items-start gap-4 px-5 pt-5 pb-3 sm:px-6', hideTitle && 'sr-only')}>
          <div className="min-w-0 flex-1">
            {eyebrow && <div className="mb-1 text-sm text-muted">{eyebrow}</div>}
            <DialogPrimitive.Title className="text-xl font-semibold tracking-tight text-ink">{title}</DialogPrimitive.Title>
            {description ? (
              <DialogPrimitive.Description className="mt-1 text-sm text-muted">{description}</DialogPrimitive.Description>
            ) : (
              <DialogPrimitive.Description className="sr-only">{typeof title === 'string' ? title : 'Dialog'}</DialogPrimitive.Description>
            )}
          </div>
          <DialogPrimitive.Close
            className="-mt-1 -mr-1 grid size-11 shrink-0 place-items-center rounded-full border border-line bg-white text-ink hover:bg-fog"
            aria-label="Close"
          >
            <X className="size-5" />
          </DialogPrimitive.Close>
        </div>
        <div className="min-h-0 flex-1 overflow-y-auto px-5 pt-1 pb-4 sm:px-6">{children}</div>
        {footer && <div className="flex flex-wrap justify-end gap-2 border-t border-line px-5 py-3 pb-safe sm:px-6">{footer}</div>}
      </DialogPrimitive.Content>
    </DialogPrimitive.Portal>
  )
}

interface SheetContentProps extends Omit<ComponentProps<typeof DialogPrimitive.Content>, 'title'> {
  title: ReactNode
  side?: 'right' | 'left' | 'bottom'
  hideHeader?: boolean
  footer?: ReactNode
}

/** Side panel: the main menu and the filter panel. */
export function SheetContent({ className, title, side = 'right', hideHeader, footer, children, ...props }: SheetContentProps) {
  const focus = useReturnFocus(props)
  return (
    <DialogPrimitive.Portal>
      <Overlay />
      <DialogPrimitive.Content
        aria-describedby={undefined}
        className={cn(
          'fixed z-50 flex flex-col bg-panel-solid shadow-raised ease-panel focus:outline-none data-[state=open]:animate-in data-[state=open]:duration-300 data-[state=closed]:animate-out data-[state=closed]:duration-200',
          side === 'right' && 'inset-y-0 right-0 w-[min(24rem,92vw)] data-[state=closed]:slide-out-to-right data-[state=open]:slide-in-from-right',
          side === 'left' && 'inset-y-0 left-0 w-[min(24rem,92vw)] data-[state=closed]:slide-out-to-left data-[state=open]:slide-in-from-left',
          side === 'bottom' && 'inset-x-0 bottom-0 max-h-[90dvh] rounded-t-[28px] data-[state=closed]:slide-out-to-bottom data-[state=open]:slide-in-from-bottom',
          className,
        )}
        {...props}
        {...focus}
      >
        <div className={cn('flex items-center justify-between border-b border-line px-5 py-4', hideHeader && 'sr-only')}>
          <DialogPrimitive.Title className="text-base font-semibold">{title}</DialogPrimitive.Title>
          <DialogPrimitive.Close
            className="-my-1 -mr-1 grid size-11 shrink-0 place-items-center rounded-full border border-line bg-white text-ink hover:bg-fog"
            aria-label="Close"
          >
            <X className="size-5" />
          </DialogPrimitive.Close>
        </div>
        <div className="min-h-0 flex-1 overflow-y-auto">{children}</div>
        {footer && <div className="border-t border-line px-5 py-3 pb-safe">{footer}</div>}
      </DialogPrimitive.Content>
    </DialogPrimitive.Portal>
  )
}
