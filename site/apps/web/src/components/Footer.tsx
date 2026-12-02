import { ProviderCarousel } from './ProviderCarousel'

export function Footer({
  providersLabel,
  motionLabel,
  onToggleMotion,
}: {
  providersLabel: string
  motionLabel: string
  onToggleMotion: () => void
}) {
  return (
    <footer className="provider-rail container-page">
      <ProviderCarousel label={providersLabel} />
      <button className="btn-ghost hero-motion" type="button" onClick={onToggleMotion}>
        {motionLabel}
      </button>
    </footer>
  )
}
