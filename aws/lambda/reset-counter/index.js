const { DynamoDBClient } = require('@aws-sdk/client-dynamodb');
const { DynamoDBDocumentClient, UpdateCommand } = require('@aws-sdk/lib-dynamodb');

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
    console.log('Reset Lambda invoked with event:', JSON.stringify(event, null, 2));
    
    try {
        // Reset counter to 0 in DynamoDB
        const updateCommand = new UpdateCommand({
            TableName: 'CounterTable',
            Key: {
                id: 'counter'
            },
            UpdateExpression: 'SET #value = :resetValue',
            ExpressionAttributeNames: {
                '#value': 'value'
            },
            ExpressionAttributeValues: {
                ':resetValue': 0
            },
            ReturnValues: 'ALL_NEW'
        });

        const result = await docClient.send(updateCommand);
        const resetValue = result.Attributes.value;

        console.log('Counter reset successfully to:', resetValue);

        const response = {
            statusCode: 200,
            headers: {
                'Content-Type': 'application/json',
                'Access-Control-Allow-Origin': '*',
                'Access-Control-Allow-Headers': 'Content-Type',
                'Access-Control-Allow-Methods': 'OPTIONS,POST,GET'
            },
            body: JSON.stringify({
                counter: resetValue
            })
        };

        console.log('Returning response:', JSON.stringify(response, null, 2));
        return response;

    } catch (error) {
        console.error('Error resetting counter:', error);

        return {
            statusCode: 500,
            headers: {
                'Content-Type': 'application/json',
                'Access-Control-Allow-Origin': '*'
            },
            body: JSON.stringify({
                message: 'Failed to reset counter'
            })
        };
    }
};
