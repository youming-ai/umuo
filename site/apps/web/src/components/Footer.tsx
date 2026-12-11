import { ProviderCarousel } from './ProviderCarousel'

export function Footer({ providersLabel }: { providersLabel: string }) {
  return (
    <footer className="provider-rail container-page">
      <ProviderCarousel label={providersLabel} />
    </footer>
  )
}
