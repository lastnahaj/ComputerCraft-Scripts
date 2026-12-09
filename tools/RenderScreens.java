import java.awt.Color;
import java.awt.Font;
import java.awt.Graphics2D;
import java.awt.RenderingHints;
import java.awt.image.BufferedImage;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import javax.imageio.ImageIO;

class RenderScreens {
    private static final int CELL_WIDTH = 11;
    private static final int CELL_HEIGHT = 18;
    private static final int BORDER = 12;

    public static void main(String[] args) throws IOException {
        if (args.length != 2) {
            throw new IllegalArgumentException("Usage: java tools/RenderScreens.java <grid directory> <image directory>");
        }
        Path destination = Files.createDirectories(Path.of(args[1]));
        try (var paths = Files.list(Path.of(args[0]))) {
            for (Path grid : paths.filter(path -> path.toString().endsWith(".grid")).sorted().toList()) {
                String name = grid.getFileName().toString().replaceFirst("\\.grid$", "");
                render(grid, destination.resolve(name + ".png"));
            }
        }
    }

    private static void render(Path grid, Path output) throws IOException {
        var lines = Files.readAllLines(grid);
        String[] dimensions = lines.getFirst().split(" ");
        int columns = Integer.parseInt(dimensions[0]);
        int rows = Integer.parseInt(dimensions[1]);
        if (lines.size() != columns * rows + 1) {
            throw new IOException("Invalid cell count in " + grid);
        }
        var image = new BufferedImage(columns * CELL_WIDTH + BORDER * 2,
                                      rows * CELL_HEIGHT + BORDER * 2, BufferedImage.TYPE_INT_RGB);
        Graphics2D graphics = image.createGraphics();
        try {
            graphics.setColor(new Color(0x334155));
            graphics.fillRect(0, 0, image.getWidth(), image.getHeight());
            graphics.setFont(new Font(Font.MONOSPACED, Font.PLAIN, 16));
            graphics.setRenderingHint(RenderingHints.KEY_TEXT_ANTIALIASING,
                                      RenderingHints.VALUE_TEXT_ANTIALIAS_ON);
            for (int index = 0; index < columns * rows; index++) {
                String[] cell = lines.get(index + 1).split(" ");
                int x = BORDER + index % columns * CELL_WIDTH;
                int y = BORDER + index / columns * CELL_HEIGHT;
                graphics.setColor(new Color(Integer.parseInt(cell[2], 16)));
                graphics.fillRect(x, y, CELL_WIDTH, CELL_HEIGHT);
                int code = Integer.parseInt(cell[0]);
                if (code != 32) {
                    graphics.setColor(new Color(Integer.parseInt(cell[1], 16)));
                    graphics.drawString(glyph(code), x + 1, y + 14);
                }
            }
        } finally {
            graphics.dispose();
        }
        if (!ImageIO.write(image, "png", output.toFile())) {
            throw new IOException("PNG writer unavailable");
        }
    }

    private static String glyph(int code) {
        return switch (code) {
            case 7 -> "\u2026";
            case 19 -> "!";
            case 30 -> "\u25B2";
            case 31 -> "\u25BC";
            default -> Character.toString(code);
        };
    }
}
