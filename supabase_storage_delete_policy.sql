-- Allow authenticated admin actions to remove uploaded banner/product images.
-- Run this once in the Supabase SQL Editor for an existing project.

DROP POLICY IF EXISTS "Authenticated users can delete product images" ON storage.objects;

CREATE POLICY "Authenticated users can delete product images"
ON storage.objects FOR DELETE
USING (
  bucket_id = 'product-images'
  AND auth.uid() IS NOT NULL
);

NOTIFY pgrst, 'reload schema';
