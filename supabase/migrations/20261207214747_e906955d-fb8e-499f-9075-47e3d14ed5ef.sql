ALTER TABLE public."Merchant"
  ADD COLUMN IF NOT EXISTS fsq_place_id TEXT,
  ADD COLUMN IF NOT EXISTS overture_id TEXT,
  ADD COLUMN IF NOT EXISTS osm_id TEXT,
  ADD COLUMN IF NOT EXISTS instagram TEXT;

CREATE UNIQUE INDEX IF NOT EXISTS idx_merchant_fsq_place_id ON public."Merchant"(fsq_place_id) WHERE fsq_place_id IS NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS idx_merchant_overture_id ON public."Merchant"(overture_id) WHERE overture_id IS NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS idx_merchant_osm_id ON public."Merchant"(osm_id) WHERE osm_id IS NOT NULL;

CREATE TABLE public.merchant_discovery_jobs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  source TEXT NOT NULL DEFAULT 'foursquare',
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','running','completed','failed')),
  filters JSONB NOT NULL DEFAULT '{}'::jsonb,
  error_message TEXT,
  created_by UUID,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  started_at TIMESTAMPTZ,
  completed_at TIMESTAMPTZ
);
CREATE INDEX idx_discovery_jobs_status ON public.merchant_discovery_jobs(status);
CREATE INDEX idx_discovery_jobs_created_at ON public.merchant_discovery_jobs(created_at DESC);

CREATE TABLE public.merchant_discovery_results (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  job_id UUID NOT NULL REFERENCES public.merchant_discovery_jobs(id) ON DELETE CASCADE,
  source TEXT NOT NULL DEFAULT 'foursquare',
  external_place_id TEXT NOT NULL,
  name TEXT NOT NULL,
  address TEXT,
  locality TEXT,
  region TEXT,
  postcode TEXT,
  country TEXT,
  latitude DOUBLE PRECISION,
  longitude DOUBLE PRECISION,
  website TEXT,
  instagram TEXT,
  facebook_id TEXT,
  tel TEXT,
  categories TEXT[],
  raw_data JSONB,
  review_status TEXT NOT NULL DEFAULT 'pending' CHECK (review_status IN ('pending','imported','rejected','duplicate')),
  persisted_merchant_id INTEGER REFERENCES public."Merchant"(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (job_id, source, external_place_id)
);
CREATE INDEX idx_discovery_results_external ON public.merchant_discovery_results(source, external_place_id);
CREATE INDEX idx_discovery_results_review_status ON public.merchant_discovery_results(review_status);
CREATE INDEX idx_discovery_results_persisted ON public.merchant_discovery_results(persisted_merchant_id);

GRANT SELECT, INSERT, UPDATE, DELETE ON public.merchant_discovery_jobs TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.merchant_discovery_results TO authenticated;
GRANT ALL ON public.merchant_discovery_jobs TO service_role;
GRANT ALL ON public.merchant_discovery_results TO service_role;

ALTER TABLE public.merchant_discovery_jobs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.merchant_discovery_results ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Admins manage discovery jobs" ON public.merchant_discovery_jobs
  FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));

CREATE POLICY "Admins manage discovery results" ON public.merchant_discovery_results
  FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));