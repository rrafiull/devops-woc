const express = require('express');
const helmet = require('helmet');
const multer = require('multer');
const fs = require('fs');
const path = require('path');
const metrics = require('prom-client');
require('dotenv').config();

const { BlobServiceClient, StorageSharedKeyCredential } = require('@azure/storage-blob');

const app = express();
const PORT = process.env.PORT || 3000;

// Where to keep the file list and temporary uploads, if not the current folder
if (process.env.DATA_DIR) {
    fs.mkdirSync(process.env.DATA_DIR, { recursive: true });
    process.chdir(process.env.DATA_DIR);
}

const upload = multer({
    dest: 'uploads/',
    limits: { fileSize: 10 * 1024 * 1024, files: 1 } // 10 MB, so nobody can fill the disk
});

const sharedKeyCredential = new StorageSharedKeyCredential(
    process.env.AZURE_STORAGE_ACCOUNT_NAME,
    process.env.AZURE_STORAGE_ACCOUNT_KEY
);

const blobServiceClient = new BlobServiceClient(
    `https://${process.env.AZURE_STORAGE_ACCOUNT_NAME}.blob.core.windows.net`,
    sharedKeyCredential
);

const containerClient = blobServiceClient.getContainerClient(process.env.AZURE_CONTAINER_NAME);

const filesDataPath = './filesData.json';

const loadFilesData = () => {
    if (fs.existsSync(filesDataPath)) {
        const data = fs.readFileSync(filesDataPath);
        return JSON.parse(data);
    }
    return [];
};

const saveFilesData = (files) => {
    fs.writeFileSync(filesDataPath, JSON.stringify(files, null, 2));
};

let files = loadFilesData();

// Security headers. The content policy only lets the page run its own scripts.
app.use(helmet({
    contentSecurityPolicy: {
        useDefaults: false,
        directives: {
            defaultSrc: ["'self'"],
            styleSrc: ["'self'", 'https://fonts.googleapis.com'],
            fontSrc: ['https://fonts.gstatic.com'],
            objectSrc: ["'none'"],
            baseUri: ["'none'"],
            formAction: ["'self'"],
            frameAncestors: ["'none'"]
        }
    }
}));

// Show which version is running, so a deployment can be checked
app.use((req, res, next) => {
    res.set('X-App-Version', process.env.APP_VERSION || 'dev');
    next();
});

// Metrics for Prometheus: CPU and memory, plus how long each request takes
metrics.collectDefaultMetrics();
const requestDuration = new metrics.Histogram({
    name: 'http_request_duration_seconds',
    help: 'How long requests take, in seconds',
    labelNames: ['method', 'route', 'status'],
    buckets: [0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1, 2.5, 5, 10]
});

app.get('/metrics', async (req, res) => {
    res.set('Content-Type', metrics.register.contentType);
    res.send(await metrics.register.metrics());
});

app.use((req, res, next) => {
    const stopTimer = requestDuration.startTimer();
    res.on('finish', () => {
        // Use the route pattern, not the full URL, so there aren't endless labels
        const route = req.route ? req.route.path : 'static';
        stopTimer({ method: req.method, route, status: res.statusCode });
    });
    next();
});

app.use(express.static(path.join(__dirname, 'public')));
app.use(express.json());

app.post('/upload', upload.single('file'), async (req, res) => {
    const fileName = req.body.note;

    if (!req.file) {
        return res.status(400).send('No file uploaded.');
    }

    try {
        if (!fileName) {
            return res.status(400).send('File name is required.');
        }

        const blobName = req.file.filename;
        await containerClient.getBlockBlobClient(blobName).uploadFile(req.file.path);

        files.push({ name: fileName, key: blobName });
        saveFilesData(files);

        res.status(200).send('File uploaded successfully.');
    } catch (err) {
        console.error('Error uploading file:', err);
        res.status(500).send('Failed to upload file.');
    } finally {
        fs.rmSync(req.file.path, { force: true }); // always remove the temporary copy
    }
});

app.get('/files', (req, res) => {
    res.json(files);
});

app.delete('/files/:key', async (req, res) => {
    const fileKey = req.params.key;

    // Only delete files on the list, not anything else in the storage container
    if (!files.some(file => file.key === fileKey)) {
        return res.status(404).send('File not found.');
    }

    try {
        await containerClient.getBlockBlobClient(fileKey).deleteIfExists();

        files = files.filter(file => file.key !== fileKey);
        saveFilesData(files);

        res.status(200).send('File deleted successfully.');
    } catch (err) {
        console.error('Error deleting file:', err);
        res.status(500).send('Failed to delete file.');
    }
});

// Express's own "not found" page would replace our content policy
app.use((req, res) => {
    res.status(404).send('Not found.');
});

// Bad uploads are the sender's mistake, not a server error
app.use((err, req, res, next) => {
    if (err instanceof multer.MulterError) {
        const tooBig = err.code === 'LIMIT_FILE_SIZE';
        return res.status(tooBig ? 413 : 400).send(tooBig ? 'File is over 10 MB.' : 'Invalid upload.');
    }
    next(err);
});

if (require.main === module) {
    app.listen(PORT, () => {
        console.log(`Server is running on port ${PORT}`);
    });
}

module.exports = app;
