// What vite-imagetools gives for an import with `as=picture`.
export type PictureSource = {
  sources: Record<string, string>;
  img: { src: string; w: number; h: number };
};

type PictureProps = {
  picture: PictureSource;
  sizes: string;
  alt?: string;
  // Loaded first instead of lazily, for pictures at the top of the page.
  priority?: boolean;
  className?: string;
};

export const Picture = ({
  picture: { sources, img },
  sizes,
  alt = "",
  priority = false,
  className,
}: PictureProps) => (
  // `contents`, so that the classes on the image work as if it stood alone.
  <picture className="contents">
    {Object.entries(sources).map(([format, srcSet]) => (
      <source
        key={format}
        type={`image/${format}`}
        srcSet={srcSet}
        sizes={sizes}
      />
    ))}
    <img
      src={img.src}
      width={img.w}
      height={img.h}
      alt={alt}
      sizes={sizes}
      loading={priority ? "eager" : "lazy"}
      fetchPriority={priority ? "high" : undefined}
      decoding="async"
      className={className}
    />
  </picture>
);
