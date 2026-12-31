package br.com.restapi.services;

import br.com.restapi.config.FileStorageConfig;
import br.com.restapi.exception.FileNotFoundException;
import br.com.restapi.exception.FileStorageException;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.core.io.Resource;
import org.springframework.core.io.UrlResource;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;
import org.springframework.web.multipart.MultipartFile;

import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.nio.file.StandardCopyOption;

@Service
public class FileStorageService {

    private static final Logger logger = LoggerFactory.getLogger(FileStorageService.class);

    private final Path fileStorageLocation;

    @Autowired
    public FileStorageService(FileStorageConfig fileStorageConfig) {
        Path path = Paths.get(fileStorageConfig.getUploadDir()).toAbsolutePath().normalize();

        this.fileStorageLocation = path;
        try {
            logger.info("Creating Directories");
            Files.createDirectories(this.fileStorageLocation);
        } catch (Exception e) {
            logger.error("Could not create the directory where files will be stored!");
            throw new FileStorageException("Could not create the directory where files will be stored!", e);
        }
    }

    public String storeFile(MultipartFile file) {

        String fileName = StringUtils.cleanPath(file.getOriginalFilename());

        try {
            Path targetLocation = resolveAndValidatePath(fileName);

            logger.info("Saving file in Disk");

            Files.copy(file.getInputStream(), targetLocation, StandardCopyOption.REPLACE_EXISTING);
            return fileName;
        } catch (FileStorageException e) {
            throw e;
        } catch (Exception e) {
            logger.error("Could not store file " + fileName + ". Please try Again!");
            throw new FileStorageException("Could not store file " + fileName + ". Please try Again!", e);
        }
    }

    public Resource loadFileAsResource(String fileName) {
        try {
            String cleanFileName = StringUtils.cleanPath(fileName);
            Path filePath = resolveAndValidatePath(cleanFileName);
            Resource resource = new UrlResource(filePath.toUri());
            if (resource.exists()) {
                return resource;
            } else {
                logger.error("File not found " + cleanFileName);
                throw new FileNotFoundException("File not found " + cleanFileName);
            }
        } catch (FileStorageException | FileNotFoundException e) {
            throw e;
        } catch (Exception e) {
            logger.error("File not found " + fileName);
            throw new FileNotFoundException("File not found " + fileName, e);
        }
    }

    private Path resolveAndValidatePath(String fileName) {
        if (fileName == null || fileName.isBlank() || fileName.contains("..")) {
            logger.error("Sorry! Filename Contains a Invalid path Sequence " + fileName);
            throw new FileStorageException("Sorry! Filename Contains a Invalid path Sequence " + fileName);
        }

        Path resolvedPath = this.fileStorageLocation.resolve(fileName).normalize();
        if (!resolvedPath.startsWith(this.fileStorageLocation) || resolvedPath.equals(this.fileStorageLocation)) {
            logger.error("Invalid file path outside storage directory: " + fileName);
            throw new FileStorageException("Invalid file path outside storage directory: " + fileName);
        }

        return resolvedPath;
    }
}
