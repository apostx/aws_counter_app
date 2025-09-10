const { DynamoDBClient } = require('@aws-sdk/client-dynamodb');
const { DynamoDBDocumentClient, GetCommand } = require('@aws-sdk/lib-dynamodb');

// Configure DynamoDB client for LocalStack
const client = new DynamoDBClient({
    region: 'us-east-1',
    endpoint: 'http://localstack:4566',
    credentials: {
        accessKeyId: 'test',
        secretAccessKey: 'test'
    }
});

const docClient = DynamoDBDocumentClient.from(client);

exports.handler = async (event) => {
    console.log('Counter Lambda invoked with event:', JSON.stringify(event, null, 2));
    
    try {
        // Get counter value from DynamoDB
        const getCommand = new GetCommand({
            TableName: 'CounterTable',
            Key: {
                id: 'counter'
            }
        });
        
        const result = await docClient.send(getCommand);
        const counterValue = result.Item ? result.Item.value : 0;
        
        const response = {
            statusCode: 200,
            headers: {
                'Content-Type': 'application/json',
                'Access-Control-Allow-Origin': '*',
                'Access-Control-Allow-Headers': 'Content-Type',
                'Access-Control-Allow-Methods': 'OPTIONS,POST,GET'
            },
            body: JSON.stringify({
                counter: counterValue
            })
        };
        
        console.log('Returning response:', JSON.stringify(response, null, 2));
        return response;
        
    } catch (error) {
        console.error('Error reading counter:', error);
        
        return {
            statusCode: 500,
            headers: {
                'Content-Type': 'application/json',
                'Access-Control-Allow-Origin': '*'
            },
            body: JSON.stringify({
                message: 'Failed to read counter'
            })
        };
    }
};
