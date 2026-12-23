import { cn } from "../lib/utils";
import { Picture, type PictureSource } from "./Picture";

// Background photos, in assets/photos/<name>.jpg.
const photos = import.meta.glob<PictureSource>("../assets/photos/*.jpg", {
  eager: true,
  import: "default",
  query: "?w=768;1280;1920;2560&format=avif;webp;jpg&as=picture",
});

type PhotoBackdropProps = {
  name: "hero" | "offline";
  priority?: boolean;
  className?: string;
};

// Fills the nearest positioned parent. Decorative, so without alt text.
export const PhotoBackdrop = ({
  name,
  className,
  ...props
}: PhotoBackdropProps) => (
  <Picture
    picture={photos[`../assets/photos/${name}.jpg`]}
    sizes="100vw"
    className={cn("absolute inset-0 size-full object-cover", className)}
    {...props}
  />
);
